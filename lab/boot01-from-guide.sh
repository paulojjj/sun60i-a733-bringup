#!/usr/bin/env bash
# DOD-BOOT-01 / DOD-DOC-01 run (#57): install Debian 13 the way docs/user-guide.md section 3 says,
# on a NEW partition of the test card, then boot it once and check that it reaches the login prompt.
# Runs on the lab VM; the board must be on the safe kernel (entry seguro, BOARD_HOST of lab.conf).
#
# Usage: boot01-from-guide.sh [--dry-run] [--build] [--size-mib N] [--reuse] <disk> <partition> <artifacts>
#   <disk>       the card as the board sees it, e.g. /dev/mmcblk0
#   <partition>  partition number, 5 or more (1-4 are the Radxa partitions and the lab trixie root)
#   <artifacts>  build.sh output (Image, dtbs/, modules.tar.gz, manifest.json) of PROFILE=release
#   --build      build first, as in guide section 2: OUT=<artifacts> PROFILE=release scripts/build.sh
#                (CROSS_COMPILE from the environment; build.sh deletes and re-creates <artifacts>)
#   --size-mib   size of the new partition when it has to be created (default 20480, like p4)
#   --reuse      the partition exists and holds a filesystem: format it anyway (it is never mounted)
#
# Guide steps and what this script does for each:
#   3.1 Radxa image, boot menu       already on the test card (not repeated; checked: / is <disk>p3)
#   3.2 kernel to /boot/teste        lab/deploy.sh <artifacts>   (replaces the lab's teste kernel)
#   3.3 resize p3, create p4         NOT repeated: p4 is the lab's trixie root. Instead the target
#                                    partition is appended in the free space after the last one
#                                    (GPT, sfdisk --append, as resize-initrd.sh does for p4)
#   3.4 trixie debootstrap tools     checked on the board (/root/trixie-tools/root), not downloaded
#   3.5 prep-trixie.sh               lab/prep-trixie.sh --mkfs --release --dev <disk>p<N> --label boot01
#   section 4, boot the new entry    console.py boot by the label's menu number; pass = login prompt
# Then the board goes back to the safe entry. Logs: logs/<date>-boot01/.
#
# Refuses: partitions 1-4, a mounted/swap target, an existing filesystem without --reuse, a non-GPT
# card, a board whose / is not <disk>p3, artifacts that are not a release profile build.
# It never touches p1-p4 and never changes `default` of extlinux.conf (prep-trixie.sh appends one
# entry, label boot01, and keeps a backup extlinux.conf.antes-boot01).
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$LAB/.." && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
only_a7a boot01-from-guide.sh

LABEL=boot01
BUILD=0; SIZE_MIB=20480; REUSE=0; DRY=0
while [ $# -gt 0 ]; do
    case $1 in
        --build) BUILD=1; shift ;;
        --size-mib) SIZE_MIB=${2:?}; shift 2 ;;
        --reuse) REUSE=1; shift ;;
        --dry-run) DRY=1; shift ;;
        -*) echo "ERROR: unknown option $1" >&2; exit 1 ;;
        *) break ;;
    esac
done
USAGE="usage: boot01-from-guide.sh [--dry-run] [--build] [--size-mib N] [--reuse] <disk> <partition> <artifacts>"
[ $# -eq 3 ] || { echo "$USAGE" >&2; exit 1; }
DISK=$1; PN=$2; ART=$3
die() { echo "ERROR: $*" >&2; exit 1; }

[[ $DISK =~ ^/dev/mmcblk[0-9]+$ ]] || die "disk must be /dev/mmcblkN (got $DISK)"
[[ $PN =~ ^[0-9]+$ ]] || die "partition must be a number (got $PN)"
[ "$PN" -ge 5 ] || die "refusing partition $PN: 1-4 are the Radxa partitions and the lab trixie root"
[[ $SIZE_MIB =~ ^[0-9]+$ ]] && [ "$SIZE_MIB" -ge 4096 ] || die "--size-mib must be >= 4096"
TGT=${DISK}p$PN

T="$BOARD_USER@$BOARD_HOST"
# shellcheck disable=SC2086
SSH() { ssh $SSH_OPTS "$T" "$@"; }
check_board "$T" || exit 1
CON() { python3 "$LAB/console.py" "$@"; }

OUT="$ROOT/logs/$(date +%Y%m%d-%H%M%S)-boot01"
mkdir -p "$OUT"
LOG="$OUT/boot01.txt"
SER="$OUT/serial.log"
say() { echo "$*" | tee -a "$LOG"; }
result() { say "RESULT $1 $2 ${3:-}"; }
{ git -C "$ROOT" rev-parse HEAD; git -C "$ROOT" status --porcelain -- lab docs/user-guide.md | sed 's/^/dirty: /'
  echo "user-guide $(git -C "$ROOT" log -1 --format=%h -- docs/user-guide.md)"; } > "$OUT/lab-sha.txt" 2>&1
say "==> BOOT-01 from the guide: $TGT (label $LABEL), logs in $OUT"

# --- guide section 2: build -------------------------------------------------------------------
if [ "$BUILD" = 1 ]; then
    say "==> guide 2: OUT=$ART PROFILE=release scripts/build.sh"
    OUT="$ART" PROFILE=release "$ROOT/scripts/build.sh" > "$OUT/build.txt" 2>&1 \
        || { tail -n 20 "$OUT/build.txt"; die "build failed ($OUT/build.txt)"; }
fi
[ -f "$ART/manifest.json" ] || die "no $ART/manifest.json"
cp "$ART/manifest.json" "$OUT/"
PROF=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("profile",""))' "$ART/manifest.json")
KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
[ "$PROF" = release ] || die "$ART is not a PROFILE=release build (profile=$PROF)"

# The run ends with two power cycles: without a plug, stop before anything is written (#232).
[ "$DRY" = 1 ] || { [ -n "${POWER_ON_CMD:-}" ] && [ -n "${POWER_OFF_CMD:-}" ]; } \
    || die "no POWER_ON_CMD/POWER_OFF_CMD in $LAB_CONF: this run needs power control"

# --- safety checks on the board (safe kernel) ---------------------------------------------------
SSH true || die "board $BOARD_HOST not reachable over SSH (is it on the safe entry?)"
[ "$(SSH 'findmnt -n -o SOURCE /')" = "${DISK}p3" ] || die "/ on the board is not ${DISK}p3 (not the safe entry?)"
SSH "[ -b $DISK ]" || die "$DISK is not a block device on the board"
SSH "sfdisk -d $DISK" > "$OUT/table-before.txt" || die "sfdisk -d $DISK failed"
grep -q '^label: gpt' "$OUT/table-before.txt" || die "$DISK is not GPT"
in_use() { SSH "grep -q '^$TGT ' /proc/mounts || grep -q '^$TGT ' /proc/swaps"; }

# --- the target partition: create it in the free space, or check the existing one --------------
if SSH "[ -b $TGT ]"; then
    in_use && die "$TGT is mounted or used as swap"
    FS=$(SSH "blkid -o value -s TYPE $TGT" || true)
    if [ -n "$FS" ] && [ "$REUSE" = 0 ]; then
        die "$TGT exists and holds $FS; pass --reuse to format it"
    fi
    say "==> $TGT exists (fs: ${FS:-none}); it will be formatted"
    [ "$DRY" = 1 ] && { say "==> dry run: stop here (table in $OUT/table-before.txt)"; exit 0; }
else
    LAST=$(awk -F'[ :]' -v d="$DISK" 'index($1, d "p") == 1 {n = substr($1, length(d) + 2); if (n + 0 > m) m = n + 0} END {print m + 0}' "$OUT/table-before.txt")
    [ "$PN" -eq $((LAST + 1)) ] || die "$TGT does not exist and is not the next number (last is p$LAST)"
    END=$(awk -F'[=,]' -v d="$DISK" 'index($1, d "p") == 1 {s = $2 + 0; z = $4 + 0; if (s + z > e) e = s + z} END {print e + 0}' "$OUT/table-before.txt")
    START=$(( (END + 2047) / 2048 * 2048 ))
    SIZE=$((SIZE_MIB * 2048))
    TOTAL=$(SSH "cat /sys/block/${DISK#/dev/}/size")
    [ "$END" -gt 0 ] && [ $((START + SIZE + 34)) -le "$TOTAL" ] \
        || die "p$PN of $SIZE_MIB MiB does not fit after sector $END (disk $TOTAL sectors)"
    say "==> creating $TGT: start=$START size=$SIZE ($SIZE_MIB MiB)"
    if [ "$DRY" = 1 ]; then
        # --dry-run: sfdisk --no-act shows the new table without writing; nothing else runs.
        SSH "echo 'start=$START, size=$SIZE, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4' | sfdisk --no-act --no-reread --append $DISK" \
            > "$OUT/table-dryrun.txt" 2>&1 || die "sfdisk --no-act failed (see $OUT/table-dryrun.txt)"
        say "==> dry run: new table in $OUT/table-dryrun.txt; nothing was written"; exit 0
    fi
    SSH "echo 'start=$START, size=$SIZE, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4' | sfdisk --no-reread --append $DISK && partx -a --nr $PN $DISK; sync" \
        >> "$LOG" 2>&1 || die "sfdisk/partx failed (see $LOG)"
    SSH "for i in 1 2 3 4 5 6 7 8 9 10; do [ -b $TGT ] && exit 0; sleep 1; done; exit 1" \
        || die "$TGT did not appear after partx"
    SSH "sfdisk -d $DISK" > "$OUT/table-after.txt"
    # p1-p4 must be byte-identical in the dump.
    diff <(grep -E "^${DISK}p[1-4] " "$OUT/table-before.txt") <(grep -E "^${DISK}p[1-4] " "$OUT/table-after.txt") \
        >> "$LOG" || die "p1-p4 changed in the table: stop and check by hand"
fi
in_use && die "$TGT is mounted or used as swap"

# --- guide 3.2: kernel to /boot/teste ---------------------------------------------------------
say "==> guide 3.2: lab/deploy.sh $ART ($KREL)"
"$LAB/deploy.sh" "$ART" > "$OUT/deploy.txt" 2>&1 || { cat "$OUT/deploy.txt"; die "deploy failed"; }

# --- guide 3.4: debootstrap from trixie ---------------------------------------------------------
SSH "[ -x /root/trixie-tools/root/usr/sbin/debootstrap ] && [ -f /root/trixie-tools/root/usr/share/keyrings/debian-archive-keyring.gpg ]" \
    || die "no trixie debootstrap/keyring in /root/trixie-tools/root (guide 3.4)"

# --- guide 3.5: prep-trixie.sh --mkfs --release --------------------------------------------------
say "==> guide 3.5: prep-trixie.sh --mkfs --release --dev $TGT --label $LABEL"
# shellcheck disable=SC2086
scp $SSH_OPTS "$LAB/prep-trixie.sh" "$T:/root/boot01-prep-trixie.sh" > /dev/null || die "scp failed"
SSH "bash /root/boot01-prep-trixie.sh --mkfs --release --dev $TGT --label $LABEL; rc=\$?; sync; exit \$rc" \
    > "$OUT/prep-trixie.txt" 2>&1 || { tail -n 30 "$OUT/prep-trixie.txt"; die "prep-trixie.sh failed"; }
tail -n 3 "$OUT/prep-trixie.txt" | tee -a "$LOG"
PARTUUID=$(SSH "blkid -s PARTUUID -o value $TGT")
SSH "cat /boot/extlinux/extlinux.conf" > "$OUT/extlinux.conf"
ENTRY=$(awk -v l="label $LABEL" '/^label /{n++} $0 == l {print n; exit}' "$OUT/extlinux.conf")
[ -n "$ENTRY" ] || die "no 'label $LABEL' in extlinux.conf"
grep -q "^default seguro" "$OUT/extlinux.conf" && result extlinux_default PASS seguro \
    || result extlinux_default FAIL "$(grep '^default' "$OUT/extlinux.conf")"

# --- guide section 4: boot the new entry ------------------------------------------------------
say "==> boot entry $ENTRY ($LABEL), PARTUUID $PARTUUID"
POS=0
if CON boot --entry "$ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-1.txt" 2>&1; then
    BOOTED=1
else
    BOOTED=0
fi
S=$(tail -c +"$((POS + 1))" "$SER" | tr -d '\r')
retries=$(echo "$S" | grep -c 'BOOT0 não apareceu' || true)
if [ "$BOOTED" = 1 ] && grep -q 'login:' <<< "$S"; then
    result boot01_login PASS "entry $ENTRY, BOOT0 retries $retries"
else
    result boot01_login FAIL "$(tr -d '\r' < "$OUT/boot-1.txt" | tail -n 1)"
fi
grep -q "Linux version $KREL " <<< "$S" && result boot01_kernel PASS "$KREL" \
    || result boot01_kernel FAIL "no 'Linux version $KREL' on the serial"
grep -q "root=PARTUUID=$PARTUUID" <<< "$S" && result boot01_root PASS "$TGT $PARTUUID" \
    || result boot01_root FAIL "kernel command line without root=PARTUUID=$PARTUUID"
# Release image: no autologin on the serial (prep-trixie.sh --release).
grep -q 'a7a-trixie login:' <<< "$S" && result boot01_release_login PASS "login prompt, no autologin" \
    || result boot01_release_login FAIL "no 'a7a-trixie login:' prompt"

say "==> back to the safe entry"
if CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt" 2>&1; then
    result safe_entry PASS
else
    result safe_entry FAIL "$(tail -n 1 "$OUT/volta-seguro.txt")"
fi
grep -q '^RESULT .* FAIL' "$LOG" && { say "BOOT-01: FAIL ($OUT)"; exit 1; }
say "BOOT-01: PASS ($OUT)"
