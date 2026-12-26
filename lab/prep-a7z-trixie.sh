#!/bin/bash
# Runs ON THE CUBIE A7Z (Radxa Debian 13 root on mmcblk1p3) (#232). Installs Debian 13 on p4
# (a7z-os2) with our kernel and adds the extlinux entry "a7z-trixie" to the Radxa menu on p3.
# It does not format, reboot or change the default entry, and it refuses a p4 that is not empty.
# Usage: prep-a7z-trixie.sh <dir with Image, manifest.json, modules.tar.gz, the A7Z DTB, aic8800/*.ko>
# LAB image: root autologin on the serial console, SSH key and Wi-Fi profile copied from the Radxa root.
set -euo pipefail
ART=$(cd "${1:?usage: prep-a7z-trixie.sh <artifacts>}" && pwd)
DEV=/dev/mmcblk1p4; NAME=a7z-trixie; SUITE=trixie; MNT=/mnt/$NAME
MIRROR=http://deb.debian.org/debian
DTB=sun60i-a733-cubie-a7z.dtb
E=/boot/extlinux/extlinux.conf
PKGS=systemd-sysv,udev,dbus,openssh-server,network-manager,systemd-timesyncd,systemd-resolved,iproute2,iputils-ping,iperf3,memtester,usbutils,pciutils,iw,wpasupplicant,bluez,lm-sensors,wireless-regdb,python3,curl,ca-certificates,kmod,busybox,less,vim-tiny,locales
die() { echo "ERROR: $*" >&2; exit 1; }

grep -qi 'cubie a7z' /proc/device-tree/model || die "this is not a Cubie A7Z"
[ "$(findmnt -n -o SOURCE /)" = /dev/mmcblk1p3 ] || die "/ is not mmcblk1p3"
[ "$(lsblk -no PARTLABEL $DEV)" = a7z-os2 ] || die "$DEV is not a7z-os2"
! findmnt -n $DEV > /dev/null || die "$DEV is mounted"
! grep -q "^label $NAME\$" $E || die "entry $NAME already exists"
for f in Image manifest.json modules.tar.gz $DTB aic8800/aic8800_fdrv.ko aic8800/aic_load_fw.ko aic8800/aic_btusb.ko; do
    [ -f "$ART/$f" ] || die "missing $ART/$f"
done
KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")

mkdir -p $MNT; mount $DEV $MNT
trap 'umount -R $MNT 2>/dev/null || true' EXIT
[ -z "$(find $MNT -mindepth 1 -maxdepth 1 ! -name lost+found)" ] || die "$DEV is not empty"

echo "== debootstrap $SUITE"
T=$(mktemp -d); chmod 755 "$T"      # unpacked only: nothing is installed on the Radxa root
(cd "$T" && apt-get download debootstrap 2>/dev/null >&2 && dpkg-deb -x debootstrap_*.deb .)
DEBOOTSTRAP_DIR=$T/usr/share/debootstrap "$T/usr/sbin/debootstrap" --arch=arm64 --variant=minbase \
    --include=$PKGS --keyring=/usr/share/keyrings/debian-archive-keyring.gpg $SUITE $MNT $MIRROR
rm -rf "$T"

echo "== configuration"
PARTUUID=$(blkid -s PARTUUID -o value $DEV)
echo $NAME > $MNT/etc/hostname
printf '127.0.0.1\tlocalhost\n127.0.1.1\t%s\n::1\tlocalhost ip6-localhost ip6-loopback\n' $NAME > $MNT/etc/hosts
{
    echo "PARTUUID=$PARTUUID / ext4 defaults,noatime 0 1"
    echo "UUID=$(blkid -s UUID -o value /dev/mmcblk1p3) /mnt/p3 ext4 defaults,nofail 0 2"
    echo "UUID=$(blkid -s UUID -o value /dev/mmcblk1p8) /mnt/data ext4 defaults,noatime,nofail 0 2"
} > $MNT/etc/fstab
mkdir -p $MNT/mnt/p3 $MNT/mnt/data
rm -f $MNT/etc/apt/sources.list
cat > $MNT/etc/apt/sources.list.d/debian.sources <<EOF
Types: deb
URIs: $MIRROR
Suites: $SUITE $SUITE-updates
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: http://security.debian.org/debian-security
Suites: $SUITE-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
install -d -m 700 $MNT/root/.ssh
install -m 600 /root/.ssh/authorized_keys $MNT/root/.ssh/authorized_keys
install -d $MNT/etc/systemd/system/serial-getty@ttyS0.service.d
cat > $MNT/etc/systemd/system/serial-getty@ttyS0.service.d/autologin.conf <<'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin root --keep-baud 115200,57600,38400,9600 - $TERM
EOF
printf '[main]\nplugins=keyfile\n[ifupdown]\nmanaged=true\n' > $MNT/etc/NetworkManager/conf.d/10-a733-lab.conf
install -m 600 /etc/NetworkManager/system-connections/casa.nmconnection $MNT/etc/NetworkManager/system-connections/
# The interface is wlx<mac> here, not wlan0 as on the vendor kernel: do not tie the profile to a name.
sed -i '/^interface-name=/d' $MNT/etc/NetworkManager/system-connections/casa.nmconnection
echo 'LANG=C.UTF-8' > $MNT/etc/default/locale
# EHCI1 sends buffers that do not start at a multiple of 16 at less than half the speed (finding 0042).
printf 'options aic8800_fdrv align_param=64\n' > $MNT/etc/modprobe.d/aic8800-a7z.conf
# The SoC watchdog resets a hung board, and the default entry (Radxa) boots.
install -d $MNT/etc/systemd/system.conf.d
printf '[Manager]\nRuntimeWatchdogSec=15s\n' > $MNT/etc/systemd/system.conf.d/10-a733-watchdog.conf
ln -sf /usr/share/zoneinfo/America/Sao_Paulo $MNT/etc/localtime
echo America/Sao_Paulo > $MNT/etc/timezone

echo "== kernel $KREL, modules and firmware"
mkdir -p "$MNT/usr/lib/modules/$KREL/updates" $MNT/usr/lib/firmware
tar -C $MNT/usr -xzf "$ART/modules.tar.gz" lib
[ -f "$MNT/usr/lib/modules/$KREL/modules.builtin" ] || die "modules.tar.gz is not for $KREL"
install -m 644 "$ART"/aic8800/*.ko "$MNT/usr/lib/modules/$KREL/updates/"
cp -a /lib/firmware/aic8800_fw $MNT/usr/lib/firmware/
chroot $MNT depmod "$KREL"
chroot $MNT modinfo -k "$KREL" -F vermagic aic8800_fdrv
chroot $MNT systemctl enable ssh NetworkManager systemd-timesyncd > /dev/null 2>&1
chroot $MNT sshd -t
chroot $MNT apt-get clean
df -h $MNT | tail -1

echo "== boot entry (not the default)"
mkdir -p /boot/$NAME
cp "$ART/Image" "$ART/$DTB" "$ART/manifest.json" /boot/$NAME/
cmp "$ART/Image" /boot/$NAME/Image
cp -n $E /root/extlinux.conf.before-$NAME
# rootwait=60 and panic=10: a kernel that cannot mount the root reboots into the default entry.
cat >> $E <<EOF

label $NAME
	menu label $NAME: Debian 13 on p4, kernel $KREL
	linux /boot/$NAME/Image
	fdt /boot/$NAME/$DTB
	append root=PARTUUID=$PARTUUID rootwait=60 rw console=ttyS0,115200 panic=10
EOF
sync
grep -nE '^(default|label)' $E
echo "READY: $NAME PARTUUID=$PARTUUID kernel=$KREL"
