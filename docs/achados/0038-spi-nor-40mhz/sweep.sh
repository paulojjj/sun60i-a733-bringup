#!/bin/sh
# VM side. For each frequency: install the DTB variant as the -spi package DTB, software reboot with
# the entry picked on the serial menu (as run.sh SOFT=1), run reads2.sh. Stops on the first failure.
B=root@10.1.50.116; K=7.4.0-rc6-a733bringup-spi+; D=/mnt/p3/boot/trixie-pkg/$K/sun60i-a733-cubie-a7a.dtb
LAB=/home/paulo/IA/cubie-a7a/sun60i-a733-bringup/lab; HERE=$(cd "$(dirname "$0")" && pwd)
for v in "$@"; do
  echo "=== $v MHz $(date +%T)"
  scp -q "$HERE/v$v.dtb" "$B:$D.new" && ssh $B "mv '$D.new' '$D' && sync" || { echo "ERROR copy $v"; exit 1; }
  (sleep 3; ssh -o ConnectTimeout=10 $B systemctl reboot) >/dev/null 2>&1 &
  timeout 600 python3 $LAB/console.py boot --entry 13 --log "$HERE/sweep-serial-$v.log" > "$HERE/sweep-boot-$v.out" 2>&1 || { echo "ERROR boot $v: $(tail -1 "$HERE/sweep-boot-$v.out")"; exit 2; }
  ok=0; for i in $(seq 1 30); do ssh -o ConnectTimeout=5 $B true 2>/dev/null && { ok=1; break; }; sleep 10; done
  [ $ok = 1 ] || { echo "ERROR no ssh after boot $v"; exit 3; }
  [ "$(ssh $B uname -r)" = "$K" ] || { echo "ERROR wrong kernel $(ssh $B uname -r)"; exit 4; }
  scp -q "$HERE/reads2.sh" $B:/root/reads2.sh && ssh $B 'sh /root/reads2.sh'
done
echo "DONE $(date +%T)"
