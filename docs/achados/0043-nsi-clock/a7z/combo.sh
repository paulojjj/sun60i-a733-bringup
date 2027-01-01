#!/bin/bash
# On the VM: Wi-Fi transmit by the board + SD read + memory copy on cpu7, all at once, 12 s.
O="-o BatchMode=yes -o ConnectTimeout=8 -o HostKeyAlias=a7z-trixie"; H=10.1.92.123
timeout 10 ssh $O root@$H 'iperf3 -s -D --one-off --idle-timeout 40'; sleep 1
timeout 40 ssh $O root@$H 'cd /root/nsi-ab; (sleep 2; e=$((SECONDS+8)); while [ $SECONDS -lt $e ]; do taskset -c 7 ./membench; done | tail -1) & echo 3 > /proc/sys/vm/drop_caches; sleep 2; s=$(date +%s%N); cat sd.dat > /dev/null; t=$(date +%s%N); awk -v n=$((t-s)) "BEGIN{printf \"COMBO sd %.2f MiB/s\n\",256e9/n}"; wait' &
echo "COMBO wifi_tx $(timeout 30 iperf3 -c $H -t 12 -R -f m | awk '/receiver/{print $7}') Mbit/s"; wait
