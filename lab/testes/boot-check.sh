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
