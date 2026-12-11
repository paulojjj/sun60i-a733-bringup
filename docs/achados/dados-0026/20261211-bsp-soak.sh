#!/usr/bin/env bash
# 2026-12-11: STAB-04 comparison, 2 h soak-mixed on the BSP safe kernel (entry 1), then rest on trixie-pkg.
set -uo pipefail
R=/home/paulo/IA/cubie-a7a/sun60i-a733-bringup; LAB=$R/lab; LOG=$R/logs/20261211-bsp-soak.log
source "$LAB/lab.conf"; O="$SSH_OPTS -o BatchMode=yes -o ConnectTimeout=10"
C=$HOME/.config/a733-lab/soak-mixed.conf
say() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }
cp "$C" "$C.bak"; printf 'SOAK_SECONDS=7200\n' >> "$C"
say "== BSP soak 2 h"
ENTRY=1 "$LAB/run-sem-tx.sh" soak-mixed 9000 >> "$LOG" 2>&1; say "rc=$?"
cp "$C.bak" "$C"
say "== rest: trixie-pkg by reboot"
python3 "$LAB/console.py" boot --entry 11 --power "ssh $O root@$BOARD_HOST systemctl reboot" --log "$R/logs/20261211-bsp-soak-serial.log" >> "$LOG" 2>&1
say "== END"
