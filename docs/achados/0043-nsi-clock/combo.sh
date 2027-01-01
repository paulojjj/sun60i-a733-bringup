#!/bin/bash
# On the board: Ethernet both ways + USB 3.0 read + SD read + memory copy on cpu7, all at once, 12 s.
cd /tmp; U=$(ls -l /sys/block/sd? | grep '/usb2/' | grep -o 'sd.$' | head -1); T=12
fr(){ fio --name=r --filename=$1 --readonly --direct=1 --ioengine=psync --rw=read --bs=1M --size=$2 --runtime=$T --time_based --output-format=terse --terse-version=3 | awk -F';' '/^3;/{printf "%.1f",$7/1024}'; }
iperf3 -c 10.1.91.11 -t $T --bidir -f m > c.eth 2>&1 &
fr /dev/$U 2G > c.usb & fr /var/tmp/nsi-ab.dat 256M > c.sd &
sleep 2; taskset -c 7 /root/nsi-ab/membench > c.mem; wait
echo "COMBO eth $(awk '/receiver/{printf "%s ",$(NF-2)}' c.eth) Mbit/s | usb $(cat c.usb) sd $(cat c.sd) MiB/s | $(cat c.mem)"
