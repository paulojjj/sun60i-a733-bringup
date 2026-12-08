#!/bin/sh
# Runs ON THE BOARD, on the BSP (run-seguro.sh) and on mainline (run.sh). DOD-CPU-01: all cores
# online and the CPU speed known. Same job as finding 0016 (md5 of 1 GiB of zeros on one core of
# each cluster) with the performance governor, so both kernels run at their top OPP.
r() { echo "RESULT $1 $2 ${3:-}"; }
uname -r
n=$(nproc); echo "METRIC nproc $n"; [ "$n" = 8 ] && r cpus_online PASS 8 || r cpus_online FAIL "$n"
P=/sys/devices/system/cpu/cpufreq
for g in $P/policy*/scaling_governor; do [ -e "$g" ] && { echo performance > "$g"; echo "$g=$(cat "$g") max=$(cat "$(dirname "$g")"/scaling_cur_freq)"; }; done
sleep 1
for c in 0 7; do
    s=$(cut -d' ' -f1 /proc/uptime)
    head -c 1073741824 /dev/zero | taskset -c $c md5sum > /dev/null
    e=$(cut -d' ' -f1 /proc/uptime)
    echo "METRIC md5_1g_cpu$c $(echo "$s $e" | awk '{printf "%.2f", $2 - $1}') s"
done
for g in $P/policy*/scaling_governor; do [ -e "$g" ] && echo schedutil > "$g" 2>/dev/null; done
r cpu_ratio_run PASS
