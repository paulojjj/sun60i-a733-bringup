#!/bin/sh
# Runs ON THE BOARD. M7 step 2 control: EHCI1/OHCI1 unbind/rebind cycles alternating the SIDDQ order
# of the sun4i-usb PHY (LAB param phy_sun4i_usb.lab_siddq_late: 0 = v4 order, 1 = old order).
# Each cycle re-runs phy_exit/phy_init of PHY1 and waits for the USB 2 device (VID:PID $DEV).
# Usage: N=200 DEV=13fe:1d00 sh ehci1-ab.sh
N=${N:-200}; DEV=${DEV:-13fe:1d00}; WAIT=${WAIT:-8}
P=/sys/module/phy_sun4i_usb/parameters/lab_siddq_late
[ -w "$P" ] || { echo "RESULT ab_param FAIL no $P"; exit 1; }
find_dev() {
    for d in /sys/bus/usb/devices/*; do
        [ -f "$d/idVendor" ] || continue
        [ "$(cat "$d/idVendor"):$(cat "$d/idProduct")" = "$DEV" ] && { echo "$(basename "$d") $(cat "$d/speed")"; return; }
    done
}
ok0=0; ok1=0; bad0=0; bad1=0
i=1
while [ "$i" -le "$N" ]; do
    late=$((i % 2))
    echo 4200000.usb > /sys/bus/platform/drivers/ehci-platform/unbind 2>/dev/null
    echo 4200400.usb > /sys/bus/platform/drivers/ohci-platform/unbind 2>/dev/null
    sleep 1
    echo "$late" > "$P"
    l0=$(dmesg | wc -l)
    echo 4200000.usb > /sys/bus/platform/drivers/ehci-platform/bind
    echo 4200400.usb > /sys/bus/platform/drivers/ohci-platform/bind
    t=0; r=""
    while [ "$t" -lt "$WAIT" ]; do r=$(find_dev); [ -n "$r" ] && break; sleep 1; t=$((t + 1)); done
    sleep 1; r=$(find_dev)
    err=$(dmesg | tail -n +"$((l0 + 1))" | grep -cE "error -(62|71|110)|unable to enumerate|not accepting address|device descriptor read")
    speed=${r##* }
    if [ "$speed" = 480 ] && [ "$err" = 0 ]; then
        eval "ok$late=\$((ok$late + 1))"; v=ok
    else
        eval "bad$late=\$((bad$late + 1))"; v=BAD
        dmesg | tail -n +"$((l0 + 1))" | grep -E "usb [0-9]+-" | tail -n 5 | sed 's/^/DMESG /'
    fi
    echo "CYCLE $i late=$late dev=${r:-none} errors=$err $v"
    i=$((i + 1))
done
echo 0 > "$P"
echo "METRIC ab_v4_order ok=$ok0 bad=$bad0"
echo "METRIC ab_old_order ok=$ok1 bad=$bad1"
