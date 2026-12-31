#!/bin/bash
# Runs ON THE A7Z (#232). Builds /boot/a7z-layout/initrd.gz: a busybox initramfs that runs
# a7z-layout-core.sh with the root unmounted and reboots. Boot it ONCE with the vendor kernel
# (mmc and ext4 are built in). This script writes only that directory: it does not touch the boot
# menu, the partition table or any filesystem.
# Usage: a7z-layout-initrd.sh <a7z-layout-core.sh>     Needs busybox-static and e2fsprogs, fdisk, cpio.
set -euo pipefail
CORE=${1:?usage: a7z-layout-initrd.sh <a7z-layout-core.sh>}
grep -qi 'cubie a7z' /proc/device-tree/model || { echo "ERROR: this is not a Cubie A7Z" >&2; exit 1; }
DISK=/dev/mmcblk1; OUT=/boot/a7z-layout
[ "$(findmnt -n -o SOURCE /)" = ${DISK}p3 ] || { echo "ERROR: / is not ${DISK}p3" >&2; exit 1; }
[ ! -b ${DISK}p4 ] || { echo "ERROR: ${DISK}p4 exists; layout already applied" >&2; exit 1; }
BB=$(command -v busybox) || { echo "ERROR: apt install busybox-static" >&2; exit 1; }
if ldd "$BB" > /dev/null 2>&1; then echo "ERROR: busybox is not static (apt install busybox-static)" >&2; exit 1; fi
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W"/{bin,sbin,dev,proc,sys,tmp}
cp "$BB" "$W/bin/busybox"
for b in e2fsck resize2fs dumpe2fs sfdisk; do
    p=$(command -v "$b"); cp -L "$p" "$W/sbin/$b"
    for l in $(ldd "$p" | grep -o '/[^ ]*'); do cp -L --parents "$l" "$W/"; done
done
for a in sh mount sleep sync reboot echo cat grep awk sed head tail mkdir; do ln -s busybox "$W/bin/$a"; done
cp "$CORE" "$W/layout.sh"
cat > "$W/init" <<EOF
#!/bin/sh
export PATH=/sbin:/bin
mount -t proc proc /proc; mount -t sysfs sys /sys; mount -t devtmpfs dev /dev
exec > /dev/console 2>&1 < /dev/console
i=0; while [ ! -b ${DISK}p3 ] && [ \$i -lt 30 ]; do sleep 1; i=\$((i+1)); done
sh /layout.sh $DISK ${DISK}p3; rc=\$?
sync
# 0 = done, 1 = nothing lost: the default entry (Radxa) boots again. 2 = keep a shell on the serial.
if [ \$rc -le 1 ]; then echo "LAYOUT: rc=\$rc, rebooting"; sleep 3; reboot -f; fi
echo "LAYOUT: rc=\$rc, shell on the serial console; do not power off"; exec sh
EOF
chmod +x "$W/init"
# Every tool must start inside the new root, or a missing library shows up only after the reboot.
for b in e2fsck resize2fs dumpe2fs sfdisk; do
    msg=$(chroot "$W" "/sbin/$b" --version 2>&1 || true)
    # e2fsprogs tools reject --version and print their version or usage
    echo "$msg" | grep -qiE 'usage|util-linux|[0-9]+\.[0-9]+' && ! echo "$msg" | grep -qiE 'shared librar|not found|no such file' \
        || { echo "ERROR: $b does not run in the initramfs: $msg" >&2; exit 1; }
done
[ "$(chroot "$W" /bin/sh -c 'echo a=1 | awk -F= "{print \$2}"')" = 1 ] || { echo "ERROR: busybox does not run in the initramfs" >&2; exit 1; }
mkdir -p $OUT
(cd "$W" && find . | cpio -o -H newc --quiet | gzip -9) > $OUT/initrd.gz
sync; ls -l $OUT/initrd.gz
