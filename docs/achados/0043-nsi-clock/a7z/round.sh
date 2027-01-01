#!/bin/bash
# On the VM: reboot the A7Z by software into <entry>, join the Wi-Fi, measure. No outlet is used.
E=$1; T=$2; SEND=${3:-systemctl reboot}; R=/home/paulo/IA/cubie-a7a/work-tmp/nsi-a7z/res; cd /home/paulo/IA/cubie-a7a/wt-a7z-k; export LAB_BOARD=a7z
export SSH_OPTS="-o BatchMode=yes -o ConnectTimeout=8 -o HostKeyAlias=a7z-trixie"; H=10.1.92.123; L=$R/$T-serial.log
timeout 280 python3 lab/console.py boot --entry $E --send "$SEND" --log $L 2>&1 | tail -2
sleep 6
timeout 80 python3 lab/console.py exec --timeout 70 --log $L -- "nmcli con modify --temporary casa 802-11-wireless.band ''; timeout 45 nmcli con up casa" 2>&1 | tail -2
timeout 20 ssh $SSH_OPTS root@$H true || { echo NO-SSH; tail -c 1200 $L; exit 1; }
{ date; echo "ENTRY $E"; timeout 150 ssh $SSH_OPTS root@$H 'bash /root/nsi-ab/board.sh; echo "ALIGN $(cat /sys/module/aic8800_fdrv/parameters/align_param)"'
for i in 1 2; do WIFI_IF=wlx18cedf6daa13 WIFI_IPERF_SECONDS=10 timeout 80 bash lab/wifi-iperf.sh $H; done; bash /home/paulo/IA/cubie-a7a/work-tmp/nsi-a7z/combo.sh; } 2>&1 | tee $R/$T.txt
echo "PANIC/OOPS lines: $(grep -a -ciE 'kernel panic|oops|BUG:|Unable to handle' $L)"
