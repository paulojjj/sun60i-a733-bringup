#!/bin/sh
# Runs ON THE BOARD: warm reboot with the CPU clusters held at a chosen frequency (#43).
# Usage: reboot-at.sh max|min|keep   (max = performance governor, min = powersave, keep = as is)
# Tests the report that, on another board, a warm reboot failed when the CPU ran above ~500 MHz.
case ${1:-keep} in
    max) g=performance ;; min) g=powersave ;; keep) g= ;; *) echo "usage: reboot-at.sh max|min|keep"; exit 1 ;;
esac
for p in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -n "$g" ] && echo "$g" > "$p/scaling_governor"
done
sleep 1
for p in /sys/devices/system/cpu/cpufreq/policy*; do
    echo "REBOOT_AT $(basename "$p") $(cat "$p/scaling_governor") $(cat "$p/scaling_cur_freq") kHz"
done
exec systemctl reboot
