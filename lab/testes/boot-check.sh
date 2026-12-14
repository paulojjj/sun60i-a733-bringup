#!/bin/sh
# Runs ON THE BOARD after every boot of lab/run-reboot.sh (DOD-BOOT-03/04, STAB-05): boot.sh plus the
# systemd and root-filesystem checks. A file, so the command typed on the serial shell stays short
# (long commands lost characters while the kernel printed to the console, 2026-12-08 campaign).
D=$(dirname "$0")
sh "$D/boot.sh"
st=$(systemctl is-system-running)
fu=$(systemctl --failed --no-legend | wc -l)
fs=$(dmesg | grep -E 'EXT4-fs \(mmcblk0p[0-9]\)' | grep -ciE 'recovery|orphan|error')
[ "$st" = running ] && echo "RESULT system_running PASS" || echo "RESULT system_running FAIL $st"
[ "$fu" = 0 ] && echo "RESULT failed_units PASS" || { echo "RESULT failed_units FAIL $fu"; systemctl --failed --no-legend; }
[ "$fs" = 0 ] && echo "RESULT root_fs_clean PASS" || echo "RESULT root_fs_clean FAIL $fs ext4 recovery/orphan/error lines"
# EHCI1/OHCI1 (bottom USB-A USB 2 pair, sun4i-usb PHY1; M7 step 2): which devices enumerated and how.
# A USB 2 device should sit on EHCI1 at 480M; one on OHCI1 at 12M is the fallback seen by Vinicius
# Pedrosa (sun4i-usb v4 2/3). Only METRIC lines: the campaign decides what is expected.
for hc in 4200000 4200400; do
    b=$(grep -l "^$hc.usb$" /sys/bus/usb/devices/usb*/serial 2>/dev/null | head -n1)
    [ -n "$b" ] || { echo "METRIC usb_$hc absent"; continue; }
    b=$(basename "$(dirname "$b")"); n=${b#usb}
    for d in /sys/bus/usb/devices/"$n"-*; do
        [ -f "$d/speed" ] && echo "METRIC usb_${hc}_dev $(basename "$d") $(cat "$d/speed")M $(cat "$d/idVendor"):$(cat "$d/idProduct")"
    done
    echo "METRIC usb_${hc}_errors $(dmesg | grep -cE "usb $n-.*(error -(62|71|110)|unable to enumerate|not accepting address|device descriptor read)")"
done
# LAB A/B switch of M7 step 2 (absent on kernels without the LAB patch).
P=/sys/module/phy_sun4i_usb/parameters/lab_siddq_late
[ -r "$P" ] && echo "METRIC lab_siddq_late $(cat "$P")"
dmesg | grep -o 'LAB: phy1 HCI_PHY_CTL 0x[0-9a-f]* at init' | head -n1 | awk '{print "METRIC phy1_hci_phy_ctl_at_init " $4}'
