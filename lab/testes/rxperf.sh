#!/bin/sh
# Roda NA PLACA. Diagnóstico do RX (iperf3 -R) — sem PASS/FAIL, só METRIC.
# Mede CPU/softirq por núcleo e o cpufreq durante o RX e repete o RX com variações
# que só mudam em tempo de execução: governor, -P 2, RPS, coalescência e afinidade do IRQ.
IF=${IF:-eth0}
S=${IPERF_SERVER:?IPERF_SERVER não definido}
T=${RXPERF_SECONDS:-10}

rx() {  # $1 = rótulo, resto = opções extras do iperf3
    tag=$1; shift
    grep '^cpu[0-9]' /proc/stat > /tmp/st0
    i0=$(awk -v i="$IF" '$0 ~ i {s=0; for(k=2;k<NF;k++) if ($k ~ /^[0-9]+$/) s+=$k; t+=s} END {print t+0}' /proc/interrupts)
    v=$(iperf3 -c "$S" -t "$T" -R -J "$@" 2>/dev/null | awk -F':[ \t]*' '/"bits_per_second"/ {v=$2} END {gsub(/[ ,]/,"",v); printf "%d", v/1e6}')
    grep '^cpu[0-9]' /proc/stat > /tmp/st1
    i1=$(awk -v i="$IF" '$0 ~ i {s=0; for(k=2;k<NF;k++) if ($k ~ /^[0-9]+$/) s+=$k; t+=s} END {print t+0}' /proc/interrupts)
    echo "METRIC rx_$tag ${v:-0} Mbit/s irq/s=$(( (i1 - i0) / T ))"
    # por núcleo: ocupado% e softirq% (campos: user nice system idle iowait irq softirq)
    awk 'NR==FNR {for(k=2;k<=8;k++) a[$1,k]=$k; next}
         {tot=0; for(k=2;k<=8;k++) {d[k]=$k-a[$1,k]; tot+=d[k]}
          if (tot>0) printf "  %s busy=%d%% sirq=%d%% irq=%d%%", $1, 100*(tot-d[5]-d[6])/tot, 100*d[8]/tot, 100*d[7]/tot}
         END {print ""}' /tmp/st0 /tmp/st1
}

echo "== cpufreq"
for p in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -d "$p" ] || continue
    echo "$(basename $p) cpus=$(cat $p/related_cpus) gov=$(cat $p/scaling_governor) cur=$(cat $p/scaling_cur_freq) max=$(cat $p/scaling_max_freq) hw_max=$(cat $p/cpuinfo_max_freq)"
done
ls /sys/devices/system/cpu/cpufreq/ >/dev/null 2>&1 || echo "sem cpufreq"
echo "== irq $IF"; grep -E "$IF|stmmac|gmac" /proc/interrupts
echo "== coalescência"; ethtool -c "$IF" 2>&1 | grep -E 'rx-usecs|rx-frames|tx-usecs|tx-frames' | tr '\n' ' '; echo
echo "== ring"; ethtool -g "$IF" 2>&1 | tr '\n' ' '; echo
echo "== offloads"; ethtool -k "$IF" 2>&1 | grep -E '^(rx-checksumming|generic-receive-offload|scatter-gather):' | tr '\n' ' '; echo

ip link set "$IF" up
i=0; while [ "$i" -lt 30 ] && ! ip -4 addr show "$IF" | grep -q inet; do sleep 1; i=$((i+1)); done

rx base
rx p2 -P 2

for p in /sys/devices/system/cpu/cpufreq/policy*; do echo performance > $p/scaling_governor 2>/dev/null; done
rx perf
rx perf_p2 -P 2

echo ff > /sys/class/net/$IF/queues/rx-0/rps_cpus 2>/dev/null && rx perf_rps
echo 0 > /sys/class/net/$IF/queues/rx-0/rps_cpus 2>/dev/null

IRQ=$(grep -E "$IF" /proc/interrupts | head -1 | cut -d: -f1 | tr -d ' ')
if [ -n "$IRQ" ]; then
    for c in 4 7; do
        echo $c > /proc/irq/$IRQ/smp_affinity_list 2>/dev/null && rx "perf_irq_cpu$c"
    done
    echo 0-7 > /proc/irq/$IRQ/smp_affinity_list 2>/dev/null
fi
rx perf_app_cpu7 -A 7

# guarda o rx-usecs atual e o restaura no fim (inclusive se o script for interrompido)
U0=$(ethtool -c "$IF" 2>/dev/null | awk '$1 == "rx-usecs:" {print $2}')
restaura() { [ -n "$U0" ] && ethtool -C "$IF" rx-usecs "$U0" >/dev/null 2>&1; }
trap 'restaura; exit 1' INT TERM
for u in 0 64 300; do
    ethtool -C "$IF" rx-usecs $u >/dev/null 2>&1 && rx "perf_rxusecs$u" || echo "ethtool -C rx-usecs $u falhou"
done
restaura && echo "rx-usecs restaurado para $U0" || echo "AVISO: rx-usecs não restaurado (original: ${U0:-?})"
exit 0
