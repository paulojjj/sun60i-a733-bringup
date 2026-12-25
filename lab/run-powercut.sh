#!/usr/bin/env bash
# Power-loss campaign on the test entry (DOD-BOOT-05). Runs on the VM WITH the serial adapter.
# Each cycle: fio-cut.sh start (writer on the root fs), wait a random 15-60 s, cut power through
# the plug and boot the test entry again, then boot-check.sh (BOOT-02 checks; root_fs_clean is
# expected to FAIL here because the journal replays, so it is not counted) and fio-cut.sh check
# (no EXT4-fs error lines; files closed before the cut verify).
#
# Usage: run-powercut.sh [--profile P] N <artifacts>
# Starts from the safe kernel (copies the tests there); ends on the safe kernel.
# Output: logs/<date>-powercut/ + resultado.json.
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
N=${1:?usage: run-powercut.sh [--profile P] N <artifacts>}
ART=${2:?artifacts (for manifest.json)}
[ -e "$SERIAL_DEV" ] || { echo "ERROR: serial adapter $SERIAL_DEV not found" >&2; exit 1; }

KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-powercut"
mkdir -p "$OUT"; cp "$ART/manifest.json" "$OUT/"
SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }
# shellcheck disable=SC2086
SSH_SAFE() { ssh $SSH_OPTS "$BOARD_USER@$BOARD_HOST" "$@"; }

if [ -n "$TEST_ENTRY_LABEL" ]; then
    TEST_ENTRY=$(SSH_SAFE "awk '/^label /{n++} \$0==\"label $TEST_ENTRY_LABEL\"{print n; exit}' /boot/extlinux/extlinux.conf")
    [ -n "$TEST_ENTRY" ] || { echo "ERROR: no entry 'label $TEST_ENTRY_LABEL'" >&2; exit 1; }
fi
check_board "$BOARD_USER@$BOARD_HOST" || exit 1
# shellcheck disable=SC2086
scp $SSH_OPTS "$LAB"/testes/boot.sh "$LAB"/testes/boot-check.sh "$LAB"/testes/fio-cut.sh \
    "$BOARD_USER@$BOARD_HOST:/root/a733-testes/" > /dev/null && SSH_SAFE sync || {
    echo "ERROR: cannot copy the tests (board on the safe kernel?)" >&2; exit 1; }
echo "==> logs in $OUT (entry $TEST_ENTRY, N=$N)"

EXE() { CON exec --log "$SER" --timeout "$1" -- "$2"; }
echo "==> first boot of the test entry"
CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-00.txt" \
    || { echo "FAIL: first boot: $(cat "$OUT/boot-00.txt")"; N=0; }
OK=0; CHECK_OK=0
for i in $(seq 1 "$N"); do
    t=$((15 + RANDOM % 46))
    echo "==> cut $i/$N after ${t}s of writing"
    EXE 60 "dmesg -n 4; sh /root/a733-testes/fio-cut.sh start" > "$OUT/start-$i.txt" 2>&1
    grep -q 'WRITER started' "$OUT/start-$i.txt" || { echo "    writer did not start"; cat "$OUT/start-$i.txt"; break; }
    sleep "$t"
    if CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-$i.txt"; then
        OK=$((OK + 1))
        f="$OUT/teste-cut-r$(printf %02d "$i").txt"
        { echo "METRIC cut_after_s $t"
          EXE 180 "dmesg -n 4; EXPECT_KREL=$KREL sh /root/a733-testes/boot-check.sh" | grep -v root_fs_clean
          EXE 1800 "sh /root/a733-testes/fio-cut.sh check"; } > "$f" 2>&1
        if grep -q '^RESULT .* FAIL' "$f"; then
            grep -E '^RESULT .* FAIL' "$f" | sed 's/^/    /'
        else
            CHECK_OK=$((CHECK_OK + 1)); echo "    OK ($(grep -o 'closed_files [0-9]*' "$f"))"
        fi
    else
        echo "    FAIL boot: $(tail -n1 "$OUT/boot-$i.txt")"
        CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" >> "$OUT/boot-$i.txt" || break
    fi
done

echo "==> back to the safe kernel (reboot)"
SAFE=FALHA
CON boot --entry "$SAFE_ENTRY" --send "systemctl reboot" --log "$SER" > "$OUT/volta-seguro.txt" && SAFE=OK
[ "$SAFE" = OK ] || { CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" \
    >> "$OUT/volta-seguro.txt" && SAFE=OK; }
{
    echo "RESULT powercut_boots $([ "$OK" -eq "$N" ] && [ "$N" -gt 0 ] && echo PASS || echo FAIL) $OK/$N"
    echo "RESULT powercut_checks $([ "$CHECK_OK" -eq "$N" ] && [ "$N" -gt 0 ] && echo PASS || echo FAIL) $CHECK_OK/$N"
} > "$OUT/teste-campaign.txt"
python3 "$LAB/summarize.py" "$OUT" "$N" "$OK" "$SAFE" > "$OUT/resultado.json"
cat "$OUT/teste-campaign.txt"
[ "$SAFE" = OK ] || { echo "WARNING: board did not return to the safe kernel: needs-human"; exit 3; }
