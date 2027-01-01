#!/bin/bash
# Cubie A7Z: NSI rate, supply, memory and microSD read. Nothing is written outside /root/nsi-ab and /tmp.
cd /root/nsi-ab; echo "KERNEL $(uname -r) UP $(cut -d. -f1 /proc/uptime)"
mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug
grep -E '^ *(nsi|mbus) ' /sys/kernel/debug/clk/clk_summary | awk '{print "CLK",$1,$5}'
for r in /sys/class/regulator/*; do [ "$(cat $r/name)" = vdd-sys ] && echo "VDD-SYS $(cat $r/microvolts)"; done
echo "TEMP $(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')"
for c in 0 7; do echo "MEM cpu$c $(taskset -c $c ./membench)"; done
for c in 0 1 2 3 4 5 6 7; do taskset -c $c ./membench > /tmp/mb$c & done; wait
awk '{r+=$2;w+=$4;c+=$6;l+=$9} END{print "MEMALL n",NR,"read",r,"write",w,"copy",c,"latency_ps_avg",l/NR}' /tmp/mb?
f=/root/nsi-ab/sd.dat; [ -f $f ] || { head -c 256M /dev/urandom > $f; sync; sha256sum $f > sd.sum; }
sdr(){ echo 3 > /proc/sys/vm/drop_caches; s=$(date +%s%N); cat $f > /dev/null; e=$(date +%s%N); awk -v n=$((e-s)) 'BEGIN{printf "%.2f",256e9/n}'; }
echo "SD read $(sdr) $(sdr) MiB/s"; echo 3 > /proc/sys/vm/drop_caches; echo "SD sum $(sha256sum -c sd.sum 2>&1)"
echo "STATE $(systemctl is-system-running) TEMP $(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')"
echo "DMESG_ERR $(dmesg -l err,crit,alert,emerg | wc -l)"; dmesg -l err,crit,alert,emerg | head -8
