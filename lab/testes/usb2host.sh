#!/bin/sh
# Runs ON THE BOARD. #181 (M7): Alastair D'Silva's USB 2.0 host v3 on the Cubie A7A, A/B against r12.
# 1) starting state: cmdline (no clk_ignore_unused), clocks of the USB 2.0 host, VBUS regulators,
#    PL2/PM5 pins; 2) the USB 2 device (VID:PID $DEV) on EHCI1 at 480M, read speed;
# 3) $N ehci1/ohci1 unbind/rebind cycles (each re-runs the PHY1 init and the clock enables).
# Read-only on the disk (dd to /dev/null). Usage: N=50 DEV=13fe:1d00 sh usb2host.sh
N=${N:-50}; DEV=${DEV:-13fe:1d00}; WAIT=${WAIT:-8}
echo "== uname"; uname -r
echo "== cmdline"; cat /proc/cmdline
grep -q clk_ignore_unused /proc/cmdline && echo "RESULT no_clk_ignore_unused FAIL" || echo "RESULT no_clk_ignore_unused PASS"
echo "== clocks"
mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug 2>/dev/null
C=/sys/kernel/debug/clk/clk_summary
if [ -r "$C" ]; then
    grep -E 'msi-lite2|ehci1|ohci1|usb-ohci|bus-otg|usb01|usb-sys|ahb-usb' "$C" | sed 's/^/CLK /'
    # enable_cnt is the 2nd column; the host controllers must hold mbus-msi-lite2 themselves (v3)
    # instead of CLK_IS_CRITICAL (v1 profile 0016).
    e=$(awk '/mbus-msi-lite2/ {print $2; exit}' "$C"); echo "METRIC msi_lite2_enable_cnt ${e:-none}"
else
    echo "CLK no clk_summary (debugfs)"
fi
echo "== regulators"
for r in /sys/class/regulator/regulator.*; do
    n=$(cat "$r/name"); case $n in *usb*) echo "REG $n $(cat "$r/state" 2>/dev/null) users=$(cat "$r/num_users")";; esac
done
echo "== pins"
python3 -I - <<'PY'
import mmap, os
fd = os.open("/dev/mem", os.O_RDONLY | os.O_SYNC)
m = memoryview(mmap.mmap(fd, 0x1000, mmap.MAP_SHARED, mmap.PROT_READ, offset=0x07025000)).cast("I")
for nome, b, n in (("PL2", 0, 2), ("PM5", 1, 5)):
    o = b * 0x30
    print("PIN %s mux=%d data=%d" % (nome, (m[(o + (n // 8) * 4) // 4] >> ((n % 8) * 4)) & 0xf, (m[(o + 0x10) // 4] >> n) & 1))
PY
echo "== boot dmesg (EHCI1/OHCI1/PHY)"
dmesg | grep -iE '4200000|4200400|4100400|ehci|ohci|usb1-vbus|HCI_PHY_CTL' | tail -n 30
berr=$(dmesg | grep -E 'usb [0-9]+-' | grep -cE "error -(62|71|110)|unable to enumerate|not accepting address|device descriptor read")
echo "METRIC boot_enum_errors $berr"
find_dev() {
    for d in /sys/bus/usb/devices/*; do
        [ -f "$d/idVendor" ] || continue
        [ "$(cat "$d/idVendor"):$(cat "$d/idProduct")" = "$DEV" ] && { echo "$(basename "$d") $(cat "$d/speed")"; return; }
    done
}
r=$(find_dev); echo "DEVICE ${r:-none}"
bus=$(readlink -f "/sys/bus/usb/devices/${r%% *}" 2>/dev/null | grep -o '4200000.usb' | head -1)
if [ "${r##* }" = 480 ] && [ -n "$bus" ]; then echo "RESULT dev_on_ehci1_480 PASS"; else echo "RESULT dev_on_ehci1_480 FAIL dev=${r:-none} bus=${bus:-other}"; fi
echo "== read"
blk=""
for b in /sys/block/sd*; do
    [ -e "$b" ] || continue
    readlink -f "$b/device" | grep -q "/${r%% *}/" && blk=$(basename "$b")
done
if [ -n "$blk" ]; then
    k=1
    while [ "$k" -le 3 ]; do
        o=$(dd if=/dev/"$blk" of=/dev/null bs=1M count=128 iflag=direct 2>&1 | tail -1); echo "READ $k $o"
        echo "$o" | grep -q 'B/s' || echo "RESULT read_$k FAIL"
        k=$((k + 1))
    done
else
    echo "RESULT read FAIL no block device for ${r:-none}"
fi
echo "== rebind cycles"
ok=0; bad=0; i=1
while [ "$i" -le "$N" ]; do
    echo 4200000.usb > /sys/bus/platform/drivers/ehci-platform/unbind 2>/dev/null
    echo 4200400.usb > /sys/bus/platform/drivers/ohci-platform/unbind 2>/dev/null
    sleep 1
    l0=$(dmesg | wc -l)
    echo 4200000.usb > /sys/bus/platform/drivers/ehci-platform/bind
    echo 4200400.usb > /sys/bus/platform/drivers/ohci-platform/bind
    t=0; r=""
    while [ "$t" -lt "$WAIT" ]; do r=$(find_dev); [ -n "$r" ] && break; sleep 1; t=$((t + 1)); done
    sleep 1; r=$(find_dev)
    err=$(dmesg | tail -n +"$((l0 + 1))" | grep -cE "error -(62|71|110)|unable to enumerate|not accepting address|device descriptor read")
    if [ "${r##* }" = 480 ] && [ "$err" = 0 ]; then ok=$((ok + 1)); v=ok; else bad=$((bad + 1)); v=BAD
        dmesg | tail -n +"$((l0 + 1))" | grep -E "usb [0-9]+-|ehci|ohci" | tail -n 5 | sed 's/^/DMESG /'
    fi
    echo "CYCLE $i dev=${r:-none} errors=$err $v"
    i=$((i + 1))
done
echo "METRIC rebind ok=$ok bad=$bad"
[ "$bad" = 0 ] && echo "RESULT rebind PASS" || echo "RESULT rebind FAIL"
