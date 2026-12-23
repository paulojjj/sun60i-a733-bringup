#!/bin/bash
# VM side (#224). Alternates two installed kernels, A = without and B = with the pinctrl fix, by
# software reboots with the entry picked on the serial menu, and runs reads2.sh (flash READ ONLY).
# Usage: ab.sh <dir with a24.dtb a40.dtb b24.dtb b40.dtb> <arm+MHz> ...   e.g. a24 b24 a40 b40
# Stops on the first lab error; never uses the power plug.
H=${BOARD:-10.1.91.112}; B=root@$H; S="ssh -o BatchMode=yes -o ConnectTimeout=8 $B"
LAB=/home/paulo/IA/cubie-a7a/wt-224/lab; HERE=$(cd "$(dirname "$0")" && pwd)
W=$1; shift; mkdir -p "$W/serial"; n=0
for t in "$@"; do
  n=$((n+1)); arm=${t:0:1}; K=7.4.0-a733bringup-pv$arm+
  P=/mnt/p3/boot/trixie-pkg/$K/sun60i-a733-cubie-a7a.dtb
  echo "=== $n $t $(date +%T)"
  E=$($S "awk -v k='$K' '/^label /{n++} index(\$0,k){print n; exit}' /mnt/p3/boot/extlinux/extlinux.conf")
  [ -n "$E" ] || { echo "ERROR no extlinux entry for $K"; exit 1; }
  scp -q -o BatchMode=yes "$W/$t.dtb" "$B:$P.new" && $S "mv '$P.new' '$P' && sync" || { echo "ERROR copy $t"; exit 1; }
  timeout 330 python3 "$LAB/console.py" boot --entry "$E" --send "systemctl reboot" \
      --log "$W/serial/$n-$t.log" > "$W/serial/$n-$t.out" 2>&1 || { echo "ERROR boot $t: $(tail -1 "$W/serial/$n-$t.out")"; exit 2; }
  ok=0; for _ in $(seq 1 20); do $S true 2>/dev/null && { ok=1; break; }; sleep 5; done
  [ $ok = 1 ] || { echo "ERROR no ssh after boot $t"; exit 3; }
  [ "$($S uname -r)" = "$K" ] || { echo "ERROR wrong kernel $($S uname -r)"; exit 4; }
  scp -q -o BatchMode=yes "$HERE/reads2.sh" $B:/root/reads2.sh && $S 'sh /root/reads2.sh'
done
echo "DONE $(date +%T)"
