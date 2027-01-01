#!/bin/bash
# On the board: NSI rate, memory, Ethernet, SD and USB 3.0 read. Read-only on the USB disk.
cd /root/nsi-ab; echo "KERNEL $(uname -r)"
mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug
grep -E '^ *(nsi|mbus) ' /sys/kernel/debug/clk/clk_summary | awk '{print "CLK",$1,$5}'
for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do echo performance > $g; done; sleep 1
echo "CPUFREQ $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_cur_freq | tr '\n' ' ') TEMP $(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')"
for c in 0 7; do echo "MEM cpu$c $(taskset -c $c ./membench)"; done
for c in 0 1 2 3 4 5 6 7; do taskset -c $c ./membench > /tmp/mb$c & done; wait; awk '{r+=$2;w+=$4;c+=$6;l+=$9} END{print "MEMALL read",r,"write",w,"copy",c,"latency_ps_avg",l/NR}' /tmp/mb?
ip(){ iperf3 -c "$1" -t 6 -f m $2 2>/dev/null | awk '/receiver/{print $7}'; }
echo "ETH tx $(ip 10.1.91.11) rx $(ip 10.1.91.11 -R)"
f=/var/tmp/nsi-ab.dat; [ -f $f ] || fio --name=p --filename=$f --rw=write --bs=1M --size=256M --direct=1 --ioengine=psync >/dev/null
fr(){ fio --name=r --filename=$1 --readonly --direct=1 --ioengine=psync --rw=$2 --bs=$3 --size=$4 --runtime=6 --time_based --output-format=terse --terse-version=3 | awk -F';' '/^3;/{printf "%.1f MiB/s %d iops",$7/1024,$8}'; }
echo "SD seq $(fr $f read 1M 256M) | rand4k $(fr $f randread 4k 256M)"
U=$(ls -l /sys/block/sd? | grep '/usb2/' | grep -o 'sd.$' | head -1); [ -n "$U" ] && echo "USB3 $U seq $(fr /dev/$U read 1M 2G) | rand4k $(fr /dev/$U randread 4k 2G)" || echo "USB3 none"
echo "DMESG_ERR $(dmesg -l err,crit,alert,emerg | wc -l)"; dmesg -l err,crit,alert,emerg | head -5
