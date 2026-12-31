#!/usr/bin/env bash
# Formats the new, EMPTY partitions p4-p8 of the A7Z card as ext4 (#232). Runs on the VM, over SSH.
# Stops before any write if the board, a partition name or its state is not the expected one; it
# never formats a mounted partition or one that already holds a filesystem. Usage: a7z-format.sh
set -euo pipefail
export LAB_BOARD=a7z
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
check_board "root@$BOARD_HOST"
# shellcheck disable=SC2086
ssh $SSH_OPTS "root@$BOARD_HOST" 'bash -s' <<'E'
set -eu
L="4:a7z-os2 5:a7z-os3 6:a7z-os4 7:a7z-boot 8:a7z-data"
[ "$(findmnt -n -o SOURCE /)" = /dev/mmcblk1p3 ] || { echo "STOP: / is not mmcblk1p3"; exit 1; }
for x in $L; do
    d=/dev/mmcblk1p${x%%:*}; l=${x#*:}
    [ "$(lsblk -no PARTLABEL "$d")" = "$l" ] || { echo "STOP: $d is not $l"; exit 1; }
    if findmnt -n "$d" > /dev/null; then echo "STOP: $d is mounted"; exit 1; fi
    # blkid -p also prints the GPT entry (PART_ENTRY_*), with rc 0; 2 = nothing found at all.
    rc=0; id=$(blkid -p -o export "$d") || rc=$?
    [ $rc -eq 0 ] || [ $rc -eq 2 ] || { echo "STOP: cannot probe $d (blkid rc=$rc)"; exit 1; }
    if echo "$id" | grep -E '^(TYPE|PTTYPE|USAGE)='; then echo "STOP: $d is not empty"; exit 1; fi
done
for x in $L; do
    d=/dev/mmcblk1p${x%%:*}; l=${x#*:}; o=()
    [ "$l" != a7z-boot ] || o=(-O '^metadata_csum_seed,^orphan_file')   # simple ext4 for U-Boot
    mkfs.ext4 -q -L "$l" "${o[@]}" "$d"
    e2fsck -f -n "$d" > /dev/null 2>&1 || { echo "STOP: $d fails e2fsck after the format"; exit 1; }
    echo "$d $l ok"
done
sync
lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID,MOUNTPOINT /dev/mmcblk1
E
