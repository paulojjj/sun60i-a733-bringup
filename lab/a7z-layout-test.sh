#!/usr/bin/env bash
# Tests a7z-layout-core.sh on the VM with a sparse image the size of the A7Z card (#232). It only
# touches its own image and the loop device it creates. Needs root. Usage: a7z-layout-test.sh
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d "$LAB/../logs/a7z-layout-test.XXXXXX"); IMG="$W/card.img"; LOOP=""
cleanup() { umount "$W/mnt" 2>/dev/null || true; [ -z "$LOOP" ] || losetup -d "$LOOP"; rm -f "$IMG"; }
trap cleanup EXIT
mkdir -p "$W/mnt"
export TMPDIR="$W"
CORE() { sh "$LAB/a7z-layout-core.sh" "$LOOP" "${LOOP}p3"; }
ok() { echo "PASS $*"; }
bad() { echo "FAIL $*"; exit 1; }
sum() { mount -o ro "${LOOP}p3" "$W/mnt"; (cd "$W/mnt" && find . -type f -exec sha256sum {} + | sort | sha256sum); umount "$W/mnt"; }

new_card() {   # $1 = p3 start
    [ -z "$LOOP" ] || { losetup -d "$LOOP"; LOOP=""; }
    rm -f "$IMG"; truncate -s 63281561600 "$IMG"
    printf 'label: gpt\nstart=32768, size=32768\nstart=65536, size=614400\nstart=%s\n' "$1" | sfdisk -q "$IMG"
    LOOP=$(losetup -fP --show "$IMG")
    [ -b "${LOOP}p3" ] || bad "no ${LOOP}p3 (loop partitions, mdev?)"
    mkfs.ext4 -q "${LOOP}p3"
    mount "${LOOP}p3" "$W/mnt"
    for i in $(seq 1 250); do head -c 10M /dev/urandom > "$W/mnt/f$i"; done   # ~2.5 GB, like the A7Z
    umount "$W/mnt"
}

echo "== unexpected p3 start: refused, table unchanged"
new_card 700416; b=$(sfdisk -d "$LOOP" | sha256sum)
if CORE > "$W/start.txt" 2>&1; then bad start; fi
[ "$b" = "$(sfdisk -d "$LOOP" | sha256sum)" ] && ok start || bad "start: table changed"

echo "== normal run: contents intact, 8 partitions, filesystems on the new ones"
new_card 679936; before=$(sum)
CORE > "$W/normal.txt" 2>&1 || { tail -20 "$W/normal.txt"; bad normal; }
losetup -d "$LOOP"; LOOP=$(losetup -fP --show "$IMG")   # like the reboot: read the new table
[ "$before" = "$(sum)" ] && ok contents || bad contents
e2fsck -f -n "${LOOP}p3" > /dev/null 2>&1 && ok "p3 fsck" || bad "p3 fsck"
for n in 4 5 6 7 8; do mkfs.ext4 -q "${LOOP}p$n"; done
[ "$before" = "$(sum)" ] && ok "p3 intact after mkfs of p4-p8" || bad "p4-p8 overlap p3"
sfdisk --verify "$LOOP" && ok table || bad table

echo "== second run: refused"
if CORE > "$W/again.txt" 2>&1; then bad again; else ok again; fi
echo "ALL PASS (logs in $W)"
