#!/usr/bin/env bash
# Runs on the VM. Boots an extlinux entry WITHOUT the serial adapter (issue #20, 2026-12-06): it sets
# "default <entry>" in the test card's extlinux.conf (backup extlinux.conf.bak-default-seguro), power
# cycles, runs a command on the board over SSH and always puts "default seguro" back and returns to
# the safe kernel. A freeze is detected by the SSH session dying and/or 6 failed pings (~60 s).
# There is no serial log, so a freeze leaves no oops: use it only for yes/no questions.
# Usage: ENTRY=trixie-lockup HOST=10.1.91.112 run-sem-serial.sh <name> <timeout_s> '<command on board>'
# Output: logs/<date>-semserial-<name>/{saida.txt,resultado.txt}
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
only_a7a run-sem-serial.sh
N=${1:?name}; TO=${2:?timeout_s}; CMD=${3:?command}
# With the TTL adapter plugged in, a power cycle without TX held in break can leave the board
# unable to start (issue #10; happened on 2026-11-30 18:37). Use lab/run-sem-tx.sh in that case,
# which holds TX during the cut. Guard restored from f59afbb (lost in the 2026-12-06 rewrite).
[ -e "${SERIAL_DEV:-/dev/ttyUSB0}" ] && [ -z "${FORCA_SEM_SERIAL:-}" ] && {
	echo "ERROR: serial adapter present (${SERIAL_DEV:-/dev/ttyUSB0}); use lab/run-sem-tx.sh (or FORCA_SEM_SERIAL=1)"; exit 1; }
# The adapter can be missing on this VM and still be wired to the board and powered (A7Z, 2026-12-25).
[ "${NO_SERIAL_ADAPTER:-0}" = 1 ] || {
	echo "ERROR: disconnect the adapter from the board, then set NO_SERIAL_ADAPTER=1 (issue #10)"; exit 1; }
export NO_SERIAL_ADAPTER
E=${ENTRY:-trixie-lockup}; H=${HOST:-${TEST_BOARD_HOST:-10.1.91.112}}; S=$BOARD_HOST
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-semserial-$N"; mkdir -p "$OUT"
SO=(-o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new)
filt() { grep -v -i -E "post-quantum|store now|openssh.com/pq"; }
espera() { local _; for _ in $(seq 1 40); do sleep 8; ssh "${SO[@]}" "root@$1" true 2>/dev/null && return 0; done; return 1; }
log() { echo "[$(date +%T)] $*" | tee -a "$OUT/resultado.txt"; }

restaura() { # board must be reachable at $1 with the card's p3 at path $2
	ssh "${SO[@]}" "root@$1" "C=$2/boot/extlinux/extlinux.conf; cp \$C.bak-default-seguro \$C && grep '^default' \$C && sync" 2>&1 | filt
}
# 1. the board must be on the safe kernel (only_a7a above; power.sh refuses without the A7A's own plug)
ssh "${SO[@]}" "root@$S" true 2>/dev/null || { "$LAB/power.sh" cycle >/dev/null; espera "$S" || { log "ERROR: safe kernel unreachable"; exit 3; }; }
check_board "root@$S" || exit 3
ssh "${SO[@]}" "root@$S" "C=/boot/extlinux/extlinux.conf; grep -q '^label $E\$' \$C || exit 1; cp \$C \$C.bak-default-seguro && sed -i 's/^default seguro\$/default $E/' \$C && grep '^default' \$C && sync" 2>&1 | filt | grep -q "default $E" \
	|| { log "ERROR: could not set default $E"; exit 3; }
"$LAB/power.sh" cycle >/dev/null
if ! espera "$H"; then
	log "ERROR: $E did not come up at $H; power cycling to restore"
	"$LAB/power.sh" cycle >/dev/null; espera "$H" && restaura "$H" /mnt/p3
else
	sleep 15
	ssh "${SO[@]}" "root@$H" 'uname -r; cat /proc/cmdline' > "$OUT/uname.txt" 2>&1
	log "running on $E ($(head -1 "$OUT/uname.txt")): $CMD"
	t0=$(date +%s)
	timeout "$TO" ssh "${SO[@]}" -o ServerAliveInterval=10 -o ServerAliveCountMax=3 "root@$H" "$CMD" 2>&1 | filt > "$OUT/saida.txt" &
	P=$!; f=0; st=OK
	while kill -0 $P 2>/dev/null; do
		sleep 10
		if ping -c1 -W2 "$H" >/dev/null; then f=0; else f=$((f + 1)); fi
		[ $f -ge 6 ] && { st=FREEZE; kill $P 2>/dev/null; break; }
	done
	wait $P; rc=$?
	if [ $st = OK ] && ! ping -c2 -W2 "$H" >/dev/null; then st=FREEZE; fi
	log "RESULT $st after $(( $(date +%s) - t0 )) s (ssh rc=$rc)"
	[ $st = FREEZE ] && { "$LAB/power.sh" cycle >/dev/null; espera "$H"; }
	restaura "$H" /mnt/p3 | tee -a "$OUT/resultado.txt"
fi
"$LAB/power.sh" cycle >/dev/null
espera "$S" && log "back on the safe kernel" || log "ATTENTION: safe kernel unreachable — needs-human"
echo "==> $OUT"
