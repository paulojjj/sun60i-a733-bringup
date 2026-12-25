#!/bin/sh
# Shrinks the A7Z root (p3) to 10 GiB and adds p4-p8 to the partition table (#232).
# Runs with p3 UNMOUNTED: inside the initramfs of a7z-layout-initrd.sh, or on a loop device in
# a7z-layout-test.sh. It creates no filesystem on p4-p8; that is done later, from the running system.
#   Usage: a7z-layout-core.sh <disk> <p3 device>
#   Exit: 0 done; 1 stopped or rolled back, p3 passes e2fsck; 2 p3 needs manual attention.
#
#   p3 10 GiB Radxa (safe) | p4 10 Debian | p5 10 Armbian | p6 10 tests | p7 2 boot | p8 8 data
#   the rest of the card stays free.
set -u
DISK=${1:?disk}; P3=${2:?p3 device}
W=${TMPDIR:-/tmp}/a7z-layout; mkdir -p "$W"
P3_START=679936            # A7Z card, read on 2026-12-25
GIB=2097152                # sectors
P3_SIZE=$((10 * GIB)); P3_BLOCKS=$((10 * 262144))   # 4 KiB blocks
LINUX=0FC63DAF-8483-4772-8E79-3D69D8477DE4

say() { echo "LAYOUT: $*"; }
# Last check before leaving with an error: is the root still consistent?
stop() {
    say "FAILED: $*"
    if e2fsck -f -n "$P3" > "$W/fsck-stop.txt" 2>&1; then say "p3 is clean"; exit 1; fi
    cat "$W/fsck-stop.txt"; say "p3 is NOT clean"; exit 2
}
fs_blocks() { dumpe2fs -h "$P3" 2>/dev/null | awk '/^Block count:/{print $3}'; }
# start, size and uuid of partitions 1-3, to prove that only the size of p3 changed
ids() { grep -E 'start=' "$1" | head -n 3 | sed 's/^[^:]*://; s/ //g' | awk -F, -v s="$2" 'NR==3 && s {$2="size=X"} {print}' OFS=,; }

# 1. Everything must be as expected before any write.
sfdisk -d "$DISK" > "$W/before" || stop "cannot read the partition table"
cat "$W/before"
[ "$(grep -c 'start=' "$W/before")" -eq 3 ] || stop "expected 3 partitions (layout already applied?)"
got=$(grep 'start=' "$W/before" | tail -n 1 | sed 's/ //g; s/.*start=//; s/,.*//')
[ "$got" = "$P3_START" ] || stop "p3 starts at $got, expected $P3_START"
end=$((P3_START + 50 * GIB))
last=$(awk '/^last-lba:/{print $2}' "$W/before")
[ -n "$last" ] && [ "$end" -le "$last" ] || stop "the card is too small (need sector $end, last is ${last:-unknown})"

# 2. Filesystem first: with the old table, a smaller filesystem still boots.
e2fsck -f -y "$P3"; [ $? -le 1 ] || stop "e2fsck before the resize"
min=$(resize2fs -P "$P3" 2>/dev/null | awk '{print $NF}')
[ -n "$min" ] && [ "$min" -lt $((P3_BLOCKS * 85 / 100)) ] || stop "root too full for 10 GiB (minimum ${min:-unknown} blocks)"
resize2fs "$P3" "$P3_BLOCKS" || stop "resize2fs"
[ "$(fs_blocks)" = "$P3_BLOCKS" ] || stop "filesystem has $(fs_blocks) blocks, expected $P3_BLOCKS"
e2fsck -f -n "$P3" || stop "e2fsck after the resize"

# 3. The whole new table in one write.
awk -v s="$P3_SIZE" '/start=/{n++; if (n==3) sub(/size= *[0-9]+/, "size=" s)} {print}' "$W/before" > "$W/new"
start=$((P3_START + P3_SIZE))
for p in "a7z-os2 10" "a7z-os3 10" "a7z-os4 10" "a7z-boot 2" "a7z-data 8"; do
    size=$((${p#* } * GIB))
    echo "start=$start, size=$size, type=$LINUX, name=\"${p% *}\"" >> "$W/new"
    start=$((start + size))
done
rollback() {
    say "restoring the old partition table"
    sfdisk --no-reread --no-tell-kernel "$DISK" < "$W/before" || { say "RESTORE FAILED: $*"; exit 2; }
    stop "$*"
}
sfdisk --no-reread --no-tell-kernel "$DISK" < "$W/new" || rollback "sfdisk"
sync
sfdisk -d "$DISK" > "$W/after" || rollback "cannot read the new table"
cat "$W/after"
[ "$(grep -c 'start=' "$W/after")" -eq 8 ] || rollback "the new table does not have 8 partitions"
[ "$(ids "$W/before" x)" = "$(ids "$W/after" x)" ] || rollback "p1-p3 changed more than the size of p3"
grep 'start=' "$W/after" | sed -n 3p | grep -qE "size= *$P3_SIZE," || rollback "wrong p3 size"
say "DONE"
