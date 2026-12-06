#!/bin/bash
# Runs ON THE BOARD (root), booted in trixie (p3 mounted at /mnt/p3) or in the safe kernel (P3=).
# Installs a kernel with the lockup detectors (issue #20: the Ethernet soak freezes the board with
# no oops) and adds the extlinux entry "trixie-lockup": the "trixie" entry with that kernel and
#   softlockup_panic=1 hung_task_panic=1 nmi_watchdog=1 (buddy hard-lockup detector)
#   irqchip.gicv3_pseudo_nmi=1 (NMI backtraces of stuck CPUs) *_all_cpu_backtrace=1
#   loglevel=8 ignore_loglevel panic=0 (stay halted after a panic so the serial keeps the trace)
#   module_blacklist=aic8800_fdrv,aic_load_fw (the 540 s freeze of 2026-12-02 was without Wi-Fi)
# The kernel goes to /boot/lockup on p3; the modules to /usr/lib/modules/<krel> on the trixie root.
# The existing entries and the default do not change. Idempotent (re-run to refresh the kernel).
# Usage (from the VM): scp lab/prep-lockup-entry.sh <out-dir>/{Image,manifest.json,modules.tar.gz} \
#   <out-dir>/dtbs/allwinner/sun60i-a733-cubie-a7a.dtb root@BOARD:/root/lockup/ &&
#   ssh root@BOARD bash /root/lockup/prep-lockup-entry.sh
set -euo pipefail
P3=${P3-/mnt/p3}; SRC=${SRC:-/root/lockup}; DTB=sun60i-a733-cubie-a7a.dtb; L=trixie-lockup
C=$P3/boot/extlinux/extlinux.conf
[ -f "$C" ] || { echo "ERROR: $C not found (mount p3 or set P3=)"; exit 1; }
for f in Image manifest.json modules.tar.gz $DTB; do [ -f "$SRC/$f" ] || { echo "ERROR: missing $SRC/$f"; exit 1; }; done
KREL=$(tar -tzf "$SRC/modules.tar.gz" | sed -n 's#^\(\./\)\?lib/modules/\([^/]*\)/.*#\2#p' | sort -u)
[ -n "$KREL" ] || { echo "ERROR: kernel release not found in modules.tar.gz"; exit 1; }

# trixie root: this system when running trixie, else p4 mounted temporarily
if [ -z "$P3" ]; then R=$(mktemp -d); mount /dev/mmcblk0p4 "$R"; else R=; fi
# the tarball holds lib/modules/...; trixie has merged /usr (/lib -> usr/lib) and a plain
# `tar -C /` would replace that symlink, so extract under usr/
tar -xzf "$SRC/modules.tar.gz" -C "$R/usr"
chroot "${R:-/}" depmod "$KREL"
[ -n "$R" ] && { umount "$R"; rmdir "$R"; }

mkdir -p "$P3/boot/lockup"
cp "$SRC/Image" "$SRC/$DTB" "$SRC/manifest.json" "$P3/boot/lockup/"
if ! grep -q "^label $L\$" "$C"; then
    cp -n "$C" "$C.antes-$L"
    A=$(awk '$0 == "label trixie" {f=1; next} /^label /{f=0} f && /^[[:space:]]*append/' "$C" | sed 's/^[[:space:]]*append //; s/ panic=[0-9]*//')
    [ -n "$A" ] || { echo "ERROR: entry trixie not found"; exit 1; }
    cat >> "$C" <<EOF

label $L
	menu label $L: trixie + lockup detectors, kernel in /boot/lockup ($KREL)
	linux /boot/lockup/Image
	fdt /boot/lockup/$DTB
	append $A panic=0 softlockup_panic=1 hung_task_panic=1 nmi_watchdog=1 irqchip.gicv3_pseudo_nmi=1 softlockup_all_cpu_backtrace=1 hardlockup_all_cpu_backtrace=1 loglevel=8 ignore_loglevel module_blacklist=aic8800_fdrv,aic_load_fw
EOF
fi
sync; grep -n "^label" "$C"; grep -A5 "^label $L\$" "$C"
