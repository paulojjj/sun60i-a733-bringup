#!/bin/bash
# Runs ON THE BOARD (any kernel). Builds /boot/resize/initrd.gz: a tiny busybox initramfs that,
# with the root filesystem unmounted, shrinks mmcblk0p3 (ext4) to P3_MIB and creates mmcblk0p4
# with P4_MIB right after it (rest of the card stays free). Boot it once through the extlinux
# entry "resize" (mainline kernel + this initrd); it reboots by itself on success and drops to a
# shell on the serial console on any error, without touching the partition table.
# Needs: busybox-static, e2fsprogs, fdisk (sfdisk).
set -euo pipefail
P3_MIB=${P3_MIB:-10240}
P4_MIB=${P4_MIB:-20480}
DISK=/dev/mmcblk0
OUT=/boot/resize
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

[ ! -b ${DISK}p4 ] || { echo "ERROR: ${DISK}p4 already exists; the resize was done" >&2; exit 1; }
[ "$(findmnt -n -o SOURCE /)" = ${DISK}p3 ] || { echo "ERROR: / is not ${DISK}p3 (the size check below assumes it)" >&2; exit 1; }
P3_START=$(sfdisk -d $DISK | awk -F'[=,]' '/p3 :/{gsub(/ /,"",$2); print $2}')
[ -n "$P3_START" ] || { echo "ERROR: p3 start not found" >&2; exit 1; }
P3_SIZE=$((P3_MIB * 2048))
P4_START=$((P3_START + P3_SIZE))
P4_SIZE=$((P4_MIB * 2048))
TOTAL=$(cat /sys/block/mmcblk0/size)
[ $((P4_START + P4_SIZE + 34)) -le "$TOTAL" ] || { echo "ERROR: does not fit" >&2; exit 1; }
BLOCKS=$((P3_MIB * 256))   # 4 KiB ext4 blocks
USED=$(df -B4096 --output=used / | tail -1)
[ "$USED" -lt $((BLOCKS * 85 / 100)) ] || { echo "ERROR: root uses $USED blocks, too close to $BLOCKS" >&2; exit 1; }

mkdir -p "$W"/{bin,sbin,dev,proc,sys,lib,usr/lib}
cp /bin/busybox "$W/bin/busybox"
file /bin/busybox | grep -q 'statically linked' || { echo "ERROR: busybox is not static (apt install busybox-static)" >&2; exit 1; }
for b in /sbin/e2fsck /sbin/resize2fs /sbin/sfdisk /sbin/dumpe2fs; do
    cp "$b" "$W/sbin/"
    for l in $(ldd "$b" | grep -o '/[^ ]*'); do cp -L --parents "$l" "$W/"; done
done
for a in sh mount umount sleep sync reboot echo cat grep awk; do ln -s busybox "$W/bin/$a"; done

cat > "$W/init" <<EOF
#!/bin/sh
export PATH=/sbin:/bin
mount -t proc proc /proc; mount -t sysfs sys /sys; mount -t devtmpfs dev /dev
fail() { echo "RESIZE: FAILED: \$*"; echo "RESIZE: partition table untouched unless stated above"; exec sh; }
i=0; while [ ! -b $DISK"p3" ] && [ \$i -lt 30 ]; do sleep 1; i=\$((i+1)); done
echo "RESIZE: before"; sfdisk -d $DISK
[ ! -b $DISK"p4" ] || fail "p4 already exists (resize already done; remove the resize entry)"
sfdisk -d $DISK | grep -q "p3 : start= *$P3_START," || fail "p3 start changed"
e2fsck -f -y ${DISK}p3; [ \$? -le 1 ] || fail "e2fsck 1"
resize2fs ${DISK}p3 $BLOCKS || fail "resize2fs shrink"
dumpe2fs -h ${DISK}p3 | grep -q "^Block count: *$BLOCKS\$" || fail "fs size is not $BLOCKS blocks"
echo "start=$P3_START, size=$P3_SIZE" | sfdisk --no-reread -N 3 $DISK || fail "sfdisk p3 (CHECK THE TABLE)"
echo "start=$P4_START, size=$P4_SIZE, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4" | sfdisk --no-reread --append $DISK || fail "sfdisk p4"
e2fsck -f -y ${DISK}p3; [ \$? -le 1 ] || fail "e2fsck 2"
echo "RESIZE: after"; sfdisk -d $DISK
echo "RESIZE: DONE"; sync; sleep 3; reboot -f
EOF
chmod +x "$W/init"
mkdir -p $OUT
(cd "$W" && find . | cpio -o -H newc --quiet | gzip -9) > $OUT/initrd.gz
echo "built $OUT/initrd.gz: p3 start=$P3_START size=$P3_SIZE, p4 start=$P4_START size=$P4_SIZE, fs blocks=$BLOCKS"
