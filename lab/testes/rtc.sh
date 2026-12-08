#!/bin/sh
# Runs ON THE BOARD (trixie). External RTC (#106, DOD-RTC-01): the HYM8563 on i2c must be rtc0, the
# device the kernel reads at boot (hctosys) and writes when NTP is synced (systohc). Writes the
# system time to it and reads it back. No battery on the lab board: keeping time across power loss
# is not tested here.
r() { echo "RESULT $1 $2 ${3:-}"; }
for d in /sys/class/rtc/rtc*; do echo "$(basename $d): $(cat $d/name)"; done
n=$(cat /sys/class/rtc/rtc0/name 2>/dev/null)
case $n in *hym8563*) r rtc0_hym8563 PASS "$n" ;; *) r rtc0_hym8563 FAIL "rtc0 is '${n:-none}'" ;; esac
HW=hwclock; command -v hwclock >/dev/null || HW="busybox hwclock"
$HW -w -u -f /dev/rtc0 2>&1
a=$(cat /sys/class/rtc/rtc0/since_epoch 2>/dev/null); b=$(date +%s)
echo "rtc0 since_epoch=$a system=$b"
[ -n "$a" ] && [ $((b - a)) -le 3 ] && [ $((a - b)) -le 3 ] && r rtc_rw PASS "write+read within 3 s" || r rtc_rw FAIL "rtc0=$a system=$b"
