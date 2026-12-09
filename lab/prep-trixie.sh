#!/bin/bash
# Runs ON THE BOARD (Radxa Debian 11 root on mmcblk0p3). Installs Debian stable (trixie) on
# mmcblk0p4 with debootstrap and adds the extlinux entry "trixie": the current test kernel
# (/boot/teste, copied to /boot/trixie so later deploys do not change it) with root on p4.
# p4 is created by lab/resize-initrd.sh. Nothing on p3 is changed except /boot/trixie/ and a new
# entry at the end of /boot/extlinux/extlinux.conf (backup: extlinux.conf.antes-trixie).
# debootstrap and the archive keyring come from trixie itself (bullseye's are too old):
#   /root/trixie-tools/root = dpkg -x of debootstrap_*.deb and debian-archive-keyring_*.deb.
# Usage: prep-trixie.sh [--mkfs] [--release] [--dev /dev/mmcblk0pN] [--label NAME]
#   --mkfs     formats p4; required on the first run
#   --release  user image: no root autologin on the serial console and no lab Wi-Fi profiles
#              (decision of the human, 2026-12-07, #57). Without it: lab image (lab/console.py needs
#              the autologin).
#   --dev      target partition (default /dev/mmcblk0p4); p1-p3 are refused
#   --label    extlinux entry label and kernel directory /boot/NAME (default trixie), so a second
#              root (DOD-BOOT-01 run, lab/boot01-from-guide.sh) does not touch the trixie entry
set -euo pipefail
DEV=/dev/mmcblk0p4
LABEL=trixie
SUITE=trixie
MIRROR=http://deb.debian.org/debian
TOOLS=/root/trixie-tools/root
KDIR=/boot/teste
DTB=sun60i-a733-cubie-a7a.dtb
PKGS=systemd-sysv,udev,dbus,openssh-server,network-manager,systemd-timesyncd,systemd-resolved,iproute2,iputils-ping,ethtool,iperf3,memtester,usbutils,pciutils,iw,wpasupplicant,bluez,lm-sensors,wireless-regdb,python3,curl,ca-certificates,kmod,busybox,less,vim-tiny,locales

KREL=$(python3 -c 'import json; print(json.load(open("/boot/teste/manifest.json"))["kernelrelease"])')
[ -d /lib/modules/$KREL ] || { echo "ERROR: /lib/modules/$KREL missing" >&2; exit 1; }

MKFS=0; RELEASE=0
while [ $# -gt 0 ]; do
    case $1 in
        --mkfs) MKFS=1 ;;
        --release) RELEASE=1 ;;
        --dev) DEV=${2:?--dev needs a partition}; shift ;;
        --label) LABEL=${2:?--label needs a name}; shift ;;
        *) echo "ERROR: unknown option $1" >&2; exit 1 ;;
    esac
    shift
done
case $DEV in /dev/mmcblk0p[1-3]) echo "ERROR: refusing $DEV (p1-p3 are the Radxa partitions)" >&2; exit 1 ;; esac
# The default label "trixie" is the lab's p4 entry and /boot/trixie: any other partition needs its own
# label, or it would replace the p4 entry's kernel and get no entry of its own (#158 review).
if [ "$DEV" != /dev/mmcblk0p4 ] && [ "$LABEL" = trixie ]; then
    echo "ERROR: $DEV needs its own --label (trixie belongs to /dev/mmcblk0p4)" >&2; exit 1
fi
[[ $LABEL =~ ^[a-z0-9][a-z0-9-]*$ ]] || { echo "ERROR: bad label $LABEL" >&2; exit 1; }
case $LABEL in seguro|teste|resize|trixie-pkg*) echo "ERROR: label $LABEL belongs to another entry" >&2; exit 1 ;; esac
MNT=/mnt/$LABEL
[ -b "$DEV" ] || { echo "ERROR: $DEV missing (run the resize step first)" >&2; exit 1; }
if grep -q "^$DEV " /proc/mounts || grep -q "^$DEV " /proc/swaps; then
    echo "ERROR: $DEV is mounted or in use as swap" >&2; exit 1
fi

if [ $MKFS = 1 ]; then
    mountpoint -q $MNT && { echo "ERROR: $MNT is mounted" >&2; exit 1; }
    mkfs.ext4 -F -L trixie $DEV
fi
mkdir -p $MNT
mountpoint -q $MNT || mount $DEV $MNT
if [ $MKFS = 0 ] && [ -e $MNT/etc/debian_version ]; then
    echo "ERROR: $DEV already has a root (Debian $(cat $MNT/etc/debian_version)); use --mkfs to reinstall," >&2
    echo "       or see finding 0013 to only refresh the kernel" >&2
    umount $MNT; exit 1
fi

echo "== debootstrap $SUITE"
DEBOOTSTRAP_DIR=$TOOLS/usr/share/debootstrap $TOOLS/usr/sbin/debootstrap \
    --arch=arm64 --variant=minbase --include=$PKGS \
    --keyring=$TOOLS/usr/share/keyrings/debian-archive-keyring.gpg \
    $SUITE $MNT $MIRROR

echo "== configuration"
PARTUUID=$(blkid -s PARTUUID -o value $DEV)
echo a7a-trixie > $MNT/etc/hostname
printf '127.0.0.1\tlocalhost\n127.0.1.1\ta7a-trixie\n::1\tlocalhost ip6-localhost ip6-loopback\n' > $MNT/etc/hosts
cat > $MNT/etc/fstab <<EOF
PARTUUID=$PARTUUID / ext4 defaults,noatime 0 1
EOF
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
# root: SSH key only (same key as the Radxa image); root has no password, so the serial console
# needs one set with passwd. Lab image only: autologin on the serial console so lab/console.py exec
# keeps working.
install -d -m 700 $MNT/root/.ssh
install -m 600 /root/.ssh/authorized_keys $MNT/root/.ssh/authorized_keys
rm -f $MNT/etc/systemd/system/serial-getty@ttyS0.service.d/autologin.conf
if [ $RELEASE = 0 ]; then
install -d $MNT/etc/systemd/system/serial-getty@ttyS0.service.d
cat > $MNT/etc/systemd/system/serial-getty@ttyS0.service.d/autologin.conf <<'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin root --keep-baud 115200,57600,38400,9600 - $TERM
EOF
fi
# NetworkManager manages every interface (Debian default only manages those absent from
# /etc/network/interfaces, which minbase does not ship).
cat > $MNT/etc/NetworkManager/conf.d/10-a733-lab.conf <<'EOF'
[main]
plugins=keyfile
[ifupdown]
managed=true
EOF
echo 'LANG=C.UTF-8' > $MNT/etc/default/locale
# systemd feeds the SoC watchdog (DOD-STAB-06): a hung board resets by itself. 15 s because the
# sunxi watchdog cannot count past 16 s (drivers/watchdog/sunxi_wdt.c, WDT_MAX_TIMEOUT).
install -d $MNT/etc/systemd/system.conf.d
printf '[Manager]\nRuntimeWatchdogSec=15s\n' > $MNT/etc/systemd/system.conf.d/10-a733-watchdog.conf
ln -sf /usr/share/zoneinfo/America/Sao_Paulo $MNT/etc/localtime
echo America/Sao_Paulo > $MNT/etc/timezone

echo "== kernel modules $KREL and firmware"
rm -rf $MNT/usr/lib/modules/$KREL
mkdir -p $MNT/usr/lib/modules
cp -a /lib/modules/$KREL $MNT/usr/lib/modules/
chroot $MNT depmod $KREL
[ -d /lib/firmware/aic8800_fw ] && mkdir -p $MNT/usr/lib/firmware && cp -a /lib/firmware/aic8800_fw $MNT/usr/lib/firmware/
# The lab runners copy tests to /root/a733-testes while the board is on the safe kernel (p3), so
# trixie mounts p3 at /mnt/p3 and uses the same directory through a symlink.
mkdir -p /root/a733-testes $MNT/mnt/p3
P3UUID=$(blkid -s UUID -o value /dev/mmcblk0p3)
grep -q ' /mnt/p3 ' $MNT/etc/fstab 2>/dev/null || echo "UUID=$P3UUID /mnt/p3 ext4 defaults,nofail 0 2" >> $MNT/etc/fstab
rm -rf $MNT/root/a733-testes && ln -s /mnt/p3/root/a733-testes $MNT/root/a733-testes

# eth0 IRQs on the big cores (finding 0015, #60): with every eth0 IRQ on CPU0 (stmmac's default
# hint, no irqbalance) bidirectional RX drops to ~500-750 Mbit/s; rx-0 on cpu7 gives 920. stmmac
# requests its IRQs when the interface opens, so this runs on every "up" of eth0.
install -d $MNT/etc/NetworkManager/dispatcher.d
cat > $MNT/etc/NetworkManager/dispatcher.d/50-a733-eth-irq <<'DISP'
#!/bin/sh
# Cubie A7A: eth0 rx IRQ on cpu7, tx IRQ on cpu6 (A76 big cores). Finding 0015, issue #60.
[ "$1" = eth0 ] && [ "$2" = up ] || exit 0
for q in rx-0:7 tx-0:6; do
    irq=$(awk -v n="eth0:${q%%:*}" '$NF == n {sub(":", "", $1); print $1}' /proc/interrupts)
    [ -n "$irq" ] && echo "${q##*:}" > "/proc/irq/$irq/smp_affinity_list"
done
exit 0
DISP
chmod 755 $MNT/etc/NetworkManager/dispatcher.d/50-a733-eth-irq
# Lab Wi-Fi profiles from the Radxa root (credentials stay on the board, never in git), so
# wifi-link of the trixie profile can associate (#54).
[ $RELEASE = 1 ] || for c in /etc/NetworkManager/system-connections/*.nmconnection; do
    [ -e "$c" ] && install -m 600 "$c" $MNT/etc/NetworkManager/system-connections/
done
chroot $MNT systemctl enable ssh NetworkManager systemd-timesyncd >/dev/null
# User image: no machine-id, so systemd makes a new one on the first boot. eth0's MAC is derived from
# it (udev MACAddressPolicy=persistent, #59): a copied card must not clone another board's MAC.
[ $RELEASE = 1 ] && { : > $MNT/etc/machine-id; rm -f $MNT/var/lib/dbus/machine-id; }
chroot $MNT apt-get clean
sync

echo "== kernel copy and extlinux entry"
mkdir -p /boot/$LABEL
cp $KDIR/Image $KDIR/$DTB $KDIR/manifest.json /boot/$LABEL/
E=/boot/extlinux/extlinux.conf
if ! grep -q "^label $LABEL\$" $E; then
    cp $E $E.antes-$LABEL
    cat >> $E <<EOF

label $LABEL
	menu label $LABEL: Debian 13 on ${DEV#/dev/}, kernel in /boot/$LABEL ($KREL)
	linux /boot/$LABEL/Image
	fdt /boot/$LABEL/$DTB
	append root=PARTUUID=$PARTUUID rootwait rw console=ttyS0,115200 earlycon panic=10 net.ifnames=0
EOF
fi
grep -n '^label' $E
umount $MNT
echo "trixie ready: PARTUUID=$PARTUUID kernel=$KREL"
