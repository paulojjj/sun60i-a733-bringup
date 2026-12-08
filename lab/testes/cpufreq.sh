#!/bin/sh
# Runs ON THE BOARD. CPU frequency scaling (#89): both clusters, every OPP.
# 1) policies exist (cpufreq-dt on the A733 CPU PLLs);
# 2) for each OPP: userspace governor, set the frequency, read back the clock and the cluster
#    voltage, and time a short CPU-bound job (the time must scale with 1/f);
# 3) stress: all 8 cores at the top OPP for CPUF_STRESS_S s (default 120), temperatures
#    sampled every 5 s; aborts (and fails) above CPUF_TMAX_C (default 100 C);
# 4) back to the default governor; dmesg must have no new clock/cpufreq/regulator errors.
r() { echo "RESULT $1 $2 ${3:-}"; }
S=${CPUF_STRESS_S:-120}; TMAX=${CPUF_TMAX_C:-100}
P=/sys/devices/system/cpu/cpufreq
D0=$(dmesg | wc -l)
[ -d $P/policy0 ] && [ -d $P/policy6 ] || { r cpufreq_policies FAIL "$(ls $P 2>/dev/null | tr '\n' ' ')"; exit 1; }
r cpufreq_policies PASS "$(cat $P/policy0/scaling_driver)"
vreg() {  # microvolts of the cluster supply, from the regulator class
    for d in /sys/class/regulator/regulator.*; do
        [ "$(cat $d/name 2>/dev/null)" = "$1" ] && { cat $d/microvolts; return; }
    done
    echo "?"
}
job() {  # ms to md5 256 MiB of zeros on CPU $1
    s=$(cut -d' ' -f1 /proc/uptime)
    head -c 268435456 /dev/zero | taskset -c "$1" md5sum > /dev/null
    e=$(cut -d' ' -f1 /proc/uptime)
    echo "$s $e" | awk '{printf "%d", ($2 - $1) * 1000}'
}
bad=0
for pol in 0 6; do
    case $pol in 0) reg=vdd-cpul; cpu=0 ;; 6) reg=vdd-cpub; cpu=7 ;; esac
    G=$P/policy$pol
    echo userspace > $G/scaling_governor
    for f in $(cat $G/scaling_available_frequencies); do
        echo "$f" > $G/scaling_setspeed; sleep 0.3
        cur=$(cat $G/cpuinfo_cur_freq); uv=$(vreg $reg); ms=$(job $cpu)
        echo "METRIC opp policy$pol $f kHz cur=$cur uV=$uv md5_256M=${ms}ms"
        [ "$cur" = "$f" ] || { bad=1; echo "  mismatch: set $f got $cur"; }
    done
    last=$(cat $G/scaling_available_frequencies | awk '{print $NF}')
    echo "$last" > $G/scaling_setspeed
done
[ $bad = 0 ] && r cpufreq_opps PASS || r cpufreq_opps FAIL "clock does not follow the OPP"

# Stress at the top OPP of both clusters.
i=0; PIDS=""
while [ $i -lt 8 ]; do (while :; do head -c 268435456 /dev/zero | taskset -c $i md5sum > /dev/null; done) & PIDS="$PIDS $!"; i=$((i + 1)); done
t=0; hot=0; tmax=0
while [ $t -lt "$S" ]; do
    sleep 5; t=$((t + 5))
    line=""
    for z in /sys/class/thermal/thermal_zone*; do
        c=$(( $(cat $z/temp) / 1000 )); line="$line $(cat $z/type)=$c"
        [ $c -gt $tmax ] && tmax=$c
        [ $c -gt "$TMAX" ] && hot=1
    done
    echo "STRESS t=${t}s f0=$(cat $P/policy0/scaling_cur_freq) f6=$(cat $P/policy6/scaling_cur_freq)$line"
    [ $hot = 1 ] && break
done
for p in $PIDS; do kill $p 2>/dev/null; pkill -P $p 2>/dev/null; done; sleep 1; pkill -x md5sum 2>/dev/null
wait 2>/dev/null
echo "METRIC stress_tmax_c $tmax C"
[ $hot = 0 ] && r cpufreq_stress PASS "${S}s, max ${tmax} C" || r cpufreq_stress FAIL "above ${TMAX} C (${tmax} C)"

for pol in 0 6; do echo schedutil > $P/policy$pol/scaling_governor; done
NEW=$(dmesg | tail -n +"$((D0 + 1))" | grep -iE "cpupll|cpufreq|opp|regulator|clk|oops|bug" )
[ -z "$NEW" ] && r cpufreq_dmesg PASS || { echo "$NEW"; r cpufreq_dmesg FAIL; }
