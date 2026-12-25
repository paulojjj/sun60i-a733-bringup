#!/usr/bin/env bash
# Warm-reboot and power-off campaign on the test entry (#43; DOD-BOOT-03, BOOT-04, STAB-05).
# Runs on the VM WITH the serial adapter. The kernel must already be installed (deploy.sh, or the
# .deb of #53 with --profile trixie, which picks the entry by label).
#
# Usage: run-reboot.sh [--profile P] reboot|poweroff|alternate N <artifacts>
#   reboot   : N x `systemctl reboot` sent on the serial shell; BOOT0, menu and login must follow
#              without a power cycle. A reboot without BOOT0 is counted (issue #10) and the board
#              is recovered with a power cycle (TX held in break).
#   poweroff : N x `systemctl poweroff`; waits for "reboot: Power down", then powers on through the
#              plug (power.sh cycle).
#   alternate: N cycles, odd = power cycle through the plug, even = `systemctl reboot` (STAB-05).
# BOOT0 retries inside console.py (power-cycle boots) are counted from the serial log notes:
# BOOT-02/03 need 0 retries.
# After every boot (pass/fail, BOOT-03): boot.sh (uname, dmesg rule), `systemctl is-system-running`
# = running, 0 failed units, and the root ext4 state: no recovery/orphan/error lines in dmesg (the
# trixie entry mounts / rw without an initramfs, so systemd never fscks it). Ends on the safe kernel. Output: logs/<date>-reboot-<mode>/ + resultado.json.
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"

PROFILE=""; TEST_ENTRY_LABEL=""
if [ "${1:-}" = "--profile" ]; then PROFILE=$2; shift 2; fi
if [ -n "$PROFILE" ]; then
    # shellcheck source=profiles/trixie.conf
    source "$LAB/profiles/$PROFILE.conf"
fi
MODE=${1:?usage: run-reboot.sh [--profile P] reboot|poweroff|alternate N <artifacts>}
N=${2:?N}
ART=${3:?artifacts (for manifest.json)}
case $MODE in reboot|poweroff|alternate) ;; *) echo "ERROR: mode must be reboot, poweroff or alternate" >&2; exit 1 ;; esac
[ -e "$SERIAL_DEV" ] || { echo "ERROR: serial adapter $SERIAL_DEV not found: this campaign needs it" >&2; exit 1; }

KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-reboot-$MODE"
mkdir -p "$OUT"; cp "$ART/manifest.json" "$OUT/"
SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }
# shellcheck disable=SC2086
# SOFT=1 starts from the running test system (e.g. trixie), whose root sees p3 on /mnt/p3.
EXTLINUX=/boot/extlinux/extlinux.conf
[ "${SOFT:-0}" = 1 ] && { BOARD_HOST=$TEST_BOARD_HOST; EXTLINUX=/mnt/p3/boot/extlinux/extlinux.conf; }
SSH_SAFE() { ssh $SSH_OPTS "$BOARD_USER@$BOARD_HOST" "$@"; }

if [ -n "$TEST_ENTRY_LABEL" ]; then
    TEST_ENTRY=$(SSH_SAFE "awk '/^label /{n++} \$0==\"label $TEST_ENTRY_LABEL\"{print n; exit}' $EXTLINUX")
    [ -n "$TEST_ENTRY" ] || { echo "ERROR: no entry 'label $TEST_ENTRY_LABEL'" >&2; exit 1; }
fi
# ENTRY_B_LABEL: A/B runs, even-numbered boots use this entry instead (e.g. a LAB command-line switch).
ENTRY_B=""
if [ -n "${ENTRY_B_LABEL:-}" ]; then
    ENTRY_B=$(SSH_SAFE "awk '/^label /{n++} \$0==\"label $ENTRY_B_LABEL\"{print n; exit}' $EXTLINUX")
    [ -n "$ENTRY_B" ] || { echo "ERROR: no entry 'label $ENTRY_B_LABEL'" >&2; exit 1; }
fi
# The tests run from /root/a733-testes (p3; trixie sees it through its symlink).
check_board "$BOARD_USER@$BOARD_HOST" || exit 1
# shellcheck disable=SC2086
scp $SSH_OPTS "$LAB"/testes/boot.sh "$LAB"/testes/boot-check.sh "$LAB"/testes/reboot-at.sh \
    "$BOARD_USER@$BOARD_HOST:/root/a733-testes/" > /dev/null && SSH_SAFE sync || {
    echo "ERROR: cannot copy the tests (board on the safe kernel?)" >&2; exit 1; }
# (sync: the first boot power-cycles the board; without it the copy was lost, 2026-12-09)
echo "==> logs in $OUT (entry $TEST_ENTRY, mode $MODE, N=$N)"

check_boot() {  # $1 = run number; writes teste-boot-rNN.txt with RESULT lines
    local f
    f="$OUT/teste-boot-r$(printf %02d "$1").txt"
    CON exec --log "$SER" --timeout 180 -- "dmesg -n 4; EXPECT_KREL=$KREL sh /root/a733-testes/boot-check.sh" \
        > "$f" 2>&1
    grep -E '^RESULT .* FAIL|^METRIC dmesg_errors' "$f" | sed 's/^/    /'
}
REBOOT_SEND="systemctl reboot"
[ -n "${REBOOT_AT:-}" ] && REBOOT_SEND="sh /root/a733-testes/reboot-at.sh $REBOOT_AT"
retries() { grep -c 'BOOT0 não apareceu (tentativa' "$SER" 2>/dev/null || true; }
# REBOOT_VIA=ssh (STAB-05, finding 0025): send the reboot command over SSH to the running test system
# instead of the serial shell, where 3 of 50 commands were lost on r10. console.py then only waits
# for BOOT0 and picks the entry. Default: serial (as before).
SSH_TEST() { ssh $SSH_OPTS -o ConnectTimeout=10 "$BOARD_USER@${TEST_BOARD_HOST:-$BOARD_HOST}" "$@"; }

# SOFT=1: no power plug unless a boot fails (memory rule "evitar tomada"): the first boot is a
# software reboot from the running board, and the board stays on the test entry at the end.
if [ "${SOFT:-0}" = 1 ]; then
    echo "==> first boot of the test entry (software reboot)"
    CON boot --entry "$TEST_ENTRY" --send "$REBOOT_SEND" --log "$SER" > "$OUT/boot-00.txt" \
        || { echo "FAIL: first boot: $(cat "$OUT/boot-00.txt")"; N=0; }
else
    echo "==> first boot of the test entry (power cycle)"
    CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-00.txt" \
        || { echo "FAIL: first boot: $(cat "$OUT/boot-00.txt")"; N=0; }
fi
OK=0; NO_BOOT0=0; OTHER=0; RETRY=0; NOT_SENT=0
for i in $(seq 1 "$N"); do
    echo "==> $MODE $i/$N"
    r0=$(retries); pos=$(wc -c < "$SER" 2>/dev/null || echo 0)
    m=$MODE
    E=$TEST_ENTRY; [ -n "$ENTRY_B" ] && [ $((i % 2)) -eq 0 ] && E=$ENTRY_B
    [ "$MODE" = alternate ] && { [ $((i % 2)) -eq 1 ] && m=cycle || m=reboot; }
    if [ "$m" = cycle ]; then
        CON boot --entry "$E" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-$i.txt"; rc=$?
    elif [ "$m" = reboot ]; then
        # REBOOT_AT=max|min holds the CPUs at that frequency for the reboot (#43); default: as is.
        if [ "${REBOOT_VIA:-serial}" = ssh ]; then
            (sleep 3; SSH_TEST "$REBOOT_SEND") > /dev/null 2>&1 &
            CON boot --entry "$E" ${UBOOT_CMD:+--uboot "$UBOOT_CMD"} --log "$SER" > "$OUT/boot-$i.txt"; rc=$?
        else
            CON boot --entry "$E" --send "$REBOOT_SEND" ${UBOOT_CMD:+--uboot "$UBOOT_CMD"} --log "$SER" > "$OUT/boot-$i.txt"; rc=$?
        fi
    else
        CON boot --entry "$E" --send "systemctl poweroff" --send-wait "reboot: Power down" \
            --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-$i.txt"; rc=$?
    fi
    RETRY=$((RETRY + $(retries) - r0))
    case $rc in
        0) OK=$((OK + 1)); echo "    OK"; check_boot "$i" ;;
        2) # Only a kernel that printed "reboot: Restarting system" and then no BOOT0 is the #10 mode;
           # otherwise the reboot command never ran (lost on the serial shell): a harness failure.
           if tail -c +"$((pos + 1))" "$SER" | grep -aq 'reboot: Restarting system\|reboot: Power down'; then
               NO_BOOT0=$((NO_BOOT0 + 1)); echo "    no BOOT0 (issue #10): power-cycle recovery"
           else
               NOT_SENT=$((NOT_SENT + 1))
               if [ "${SOFT:-0}" = 1 ]; then
                   # The board is up: reboot it over SSH instead of the power plug (rule: plug only on a hang).
                   echo "    reboot command did not run (serial shell): reboot over SSH"
                   (sleep 3; SSH_SAFE "systemctl reboot") > /dev/null 2>&1 &
                   CON boot --entry "$E" ${UBOOT_CMD:+--uboot "$UBOOT_CMD"} --log "$SER" >> "$OUT/boot-$i.txt" && { check_boot "$i"; continue; }
               else
                   echo "    reboot command did not run (serial shell): power-cycle recovery"
               fi
           fi
           CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" >> "$OUT/boot-$i.txt" || break ;;
        *) OTHER=$((OTHER + 1)); echo "    FAIL rc=$rc: $(tail -n1 "$OUT/boot-$i.txt")"
           CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" >> "$OUT/boot-$i.txt" || break ;;
    esac
done

SAFE=FALHA
if [ "${SOFT:-0}" = 1 ] && [ "$N" -gt 0 ] && [ "$OTHER" -eq 0 ]; then
    echo "==> SOFT=1: the board stays on the test entry"; SAFE=OK
else
    echo "==> back to the safe kernel"
    CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt" && SAFE=OK
fi
{
    echo "RESULT ${MODE}_ok $([ "$OK" -eq "$N" ] && [ "$N" -gt 0 ] && echo PASS || echo FAIL) $OK/$N"
    echo "METRIC no_boot0 $NO_BOOT0"
    echo "METRIC boot0_retries $RETRY"
    echo "RESULT boot0_first_try $([ "$NO_BOOT0" -eq 0 ] && [ "$RETRY" -eq 0 ] && echo PASS || echo FAIL) no_boot0=$NO_BOOT0 retries=$RETRY"
    echo "METRIC other_failures $OTHER"
    echo "METRIC reboot_not_run $NOT_SENT"
} > "$OUT/teste-campaign.txt"
python3 "$LAB/summarize.py" "$OUT" "$N" "$OK" "$SAFE" > "$OUT/resultado.json"
cat "$OUT/teste-campaign.txt"
[ "$SAFE" = OK ] || { echo "WARNING: board did not return to the safe kernel: needs-human"; exit 3; }
