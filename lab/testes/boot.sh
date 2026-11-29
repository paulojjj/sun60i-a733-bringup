#!/bin/sh
# Roda NA PLACA. Checagens básicas do boot. Saída: linhas RESULT/METRIC.
r() { echo "RESULT $1 $2 ${3:-}"; }

KREL=$(uname -r)
if [ -n "${EXPECT_KREL:-}" ] && [ "$KREL" = "$EXPECT_KREL" ]; then r kernel PASS "$KREL"; else r kernel FAIL "$KREL"; fi

CPUS=$(grep -c ^processor /proc/cpuinfo)
echo "METRIC cpus $CPUS"
[ "$CPUS" -eq 8 ] && r cpus PASS 8 || r cpus FAIL "$CPUS"

MEM=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
echo "METRIC mem_total $MEM MiB"

if grep -q " / " /proc/mounts; then r rootfs PASS; else r rootfs FAIL; fi

ERRS=$(dmesg --level=err,crit,alert,emerg 2>/dev/null | wc -l)
echo "METRIC dmesg_errors $ERRS"
dmesg --level=err,crit,alert,emerg 2>/dev/null | head -n 30 | sed 's/^/DMESG_ERR /'

for z in /sys/class/thermal/thermal_zone*/temp; do
    [ -r "$z" ] && echo "METRIC temp_$(basename "$(dirname "$z")") $(( $(cat "$z") / 1000 )) C"
done
exit 0
