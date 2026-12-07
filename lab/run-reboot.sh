#!/usr/bin/env bash
# Warm-reboot and power-off campaign on the test entry (#43; DOD-BOOT-03, BOOT-04, STAB-05).
# Runs on the VM WITH the serial adapter. The kernel must already be installed (deploy.sh, or the
# .deb of #53 with --profile trixie, which picks the entry by label).
#
# Usage: run-reboot.sh [--profile P] reboot|poweroff N <artifacts>
#   reboot   : N x `systemctl reboot` sent on the serial shell; BOOT0, menu and login must follow
#              without a power cycle. A reboot without BOOT0 is counted (issue #10) and the board
#              is recovered with a power cycle (TX held in break).
#   poweroff : N x `systemctl poweroff`; waits for "reboot: Power down", then powers on through the
#              plug (power.sh cycle).
# After every boot: lab/testes/boot.sh (uname, dmesg rule, `systemctl is-system-running`) and the
# root fsck state. Ends on the safe kernel. Output: logs/<date>-reboot-<mode>/ + resultado.json.
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab.conf.example
source "$LAB/lab.conf"

PROFILE=""; TEST_ENTRY_LABEL=""
if [ "${1:-}" = "--profile" ]; then PROFILE=$2; shift 2; fi
if [ -n "$PROFILE" ]; then
    # shellcheck source=profiles/trixie.conf
    source "$LAB/profiles/$PROFILE.conf"
fi
MODE=${1:?usage: run-reboot.sh [--profile P] reboot|poweroff N <artifacts>}
N=${2:?N}
ART=${3:?artifacts (for manifest.json)}
case $MODE in reboot|poweroff) ;; *) echo "ERROR: mode must be reboot or poweroff" >&2; exit 1 ;; esac
[ -e "$SERIAL_DEV" ] || { echo "ERROR: serial adapter $SERIAL_DEV not found: this campaign needs it" >&2; exit 1; }

KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-reboot-$MODE"
mkdir -p "$OUT"; cp "$ART/manifest.json" "$OUT/"
SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }
# shellcheck disable=SC2086
SSH_SAFE() { ssh $SSH_OPTS "$BOARD_USER@$BOARD_HOST" "$@"; }

if [ -n "$TEST_ENTRY_LABEL" ]; then
    TEST_ENTRY=$(SSH_SAFE "awk '/^label /{n++} \$0==\"label $TEST_ENTRY_LABEL\"{print n; exit}' /boot/extlinux/extlinux.conf")
    [ -n "$TEST_ENTRY" ] || { echo "ERROR: no entry 'label $TEST_ENTRY_LABEL'" >&2; exit 1; }
fi
# The tests run from /root/a733-testes (p3; trixie sees it through its symlink).
# shellcheck disable=SC2086
scp $SSH_OPTS "$LAB"/testes/boot.sh "$BOARD_USER@$BOARD_HOST:/root/a733-testes/" > /dev/null || {
    echo "ERROR: cannot copy the tests (board on the safe kernel?)" >&2; exit 1; }
echo "==> logs in $OUT (entry $TEST_ENTRY, mode $MODE, N=$N)"

check_boot() {  # $1 = run number; writes teste-boot-rNN.txt
    local f
    f="$OUT/teste-boot-r$(printf %02d "$1").txt"
    CON exec --log "$SER" --timeout 180 -- \
        "EXPECT_KREL=$KREL sh /root/a733-testes/boot.sh; echo \"METRIC system_state \$(systemctl is-system-running)\"; echo \"METRIC failed_units \$(systemctl --failed --no-legend | wc -l)\"; echo \"METRIC root_fsck \$(journalctl -b -u systemd-fsck-root --no-pager -o cat 2>/dev/null | grep -c -i -E 'error|fix|unclean')\"" \
        > "$f" 2>&1
    grep -E '^RESULT .* FAIL|^METRIC (system_state|failed_units|root_fsck|dmesg_errors)' "$f" | sed 's/^/    /'
}

echo "==> first boot of the test entry (power cycle)"
CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-00.txt" \
    || { echo "FAIL: first boot: $(cat "$OUT/boot-00.txt")"; N=0; }
OK=0; NO_BOOT0=0; OTHER=0
for i in $(seq 1 "$N"); do
    echo "==> $MODE $i/$N"
    if [ "$MODE" = reboot ]; then
        CON boot --entry "$TEST_ENTRY" --send "systemctl reboot" --log "$SER" > "$OUT/boot-$i.txt"; rc=$?
    else
        CON boot --entry "$TEST_ENTRY" --send "systemctl poweroff" --send-wait "reboot: Power down" \
            --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-$i.txt"; rc=$?
    fi
    case $rc in
        0) OK=$((OK + 1)); echo "    OK"; check_boot "$i" ;;
        2) NO_BOOT0=$((NO_BOOT0 + 1)); echo "    no BOOT0 (issue #10): power-cycle recovery"
           CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" >> "$OUT/boot-$i.txt" || break ;;
        *) OTHER=$((OTHER + 1)); echo "    FAIL rc=$rc: $(tail -n1 "$OUT/boot-$i.txt")"
           CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" >> "$OUT/boot-$i.txt" || break ;;
    esac
done

echo "==> back to the safe kernel"
SAFE=FALHA
CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt" && SAFE=OK
{
    echo "RESULT ${MODE}_ok $([ "$OK" -eq "$N" ] && [ "$N" -gt 0 ] && echo PASS || echo FAIL) $OK/$N"
    echo "METRIC no_boot0 $NO_BOOT0"
    echo "METRIC other_failures $OTHER"
} > "$OUT/teste-campaign.txt"
python3 "$LAB/summarize.py" "$OUT" "$N" "$OK" "$SAFE" > "$OUT/resultado.json"
cat "$OUT/teste-campaign.txt"
[ "$SAFE" = OK ] || { echo "WARNING: board did not return to the safe kernel: needs-human"; exit 3; }
