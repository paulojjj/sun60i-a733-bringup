#!/usr/bin/env bash
# #181 A/B: r12 (entry 14, USB 2.0 host v1 profile) vs r13 (entry 13, USB 2.0 host v3), software reboots only.
set -uo pipefail
LAB=/home/paulo/IA/cubie-a7a/wt-r13/lab; D=$(cd "$(dirname "$0")" && pwd)
source "$LAB/lab.conf"; T=$BOARD_USER@10.1.50.116
ROUNDS=${ROUNDS:-3}; N=${N:-50}
for r in $(seq 1 "$ROUNDS"); do
  for side in A B; do
    if [ $side = A ]; then E=14; K=r12; else E=13; K=r13; fi
    tag="round$r-$side-$K"
    echo "START $tag $(date -u +%H:%M:%S)"
    python3 "$LAB/console.py" boot --entry $E --send "systemctl reboot" --log "$D/serial-$tag.log" > "$D/boot-$tag.txt" 2>&1 \
      || { echo "ABORT boot failed $tag (see boot-$tag.txt)"; exit 2; }
    ok=0; for i in $(seq 1 60); do ssh $SSH_OPTS -o ConnectTimeout=5 $T true 2>/dev/null && { ok=1; break; }; sleep 5; done
    [ $ok = 1 ] || { echo "ABORT no ssh after boot $tag"; exit 3; }
    u=$(ssh $SSH_OPTS $T uname -r); case $u in *-$K+) ;; *) echo "ABORT wrong kernel $u for $tag"; exit 4;; esac
    scp -q $SSH_OPTS "$LAB/testes/usb2host.sh" $T:/root/usb2host.sh
    timeout 1800 ssh $SSH_OPTS $T "N=$N sh /root/usb2host.sh" > "$D/test-$tag.txt" 2>&1 || echo "WARN test exit $? $tag"
    echo "DONE $tag $(grep -E '^(RESULT|METRIC)' "$D/test-$tag.txt" | grep -E 'FAIL|rebind|msi_lite2|boot_enum' | tr '\n' ' ')"
  done
done
echo "END"
