#!/bin/sh
# Runs ON THE BOARD (trixie). Bluetooth of the AIC8800 combo (DOD-BT-01, #61): the vendor
# aic_btusb driver (aic8800-usb-modules package) must register an HCI controller that BlueZ can
# power on and scan with. Pairing is not tested here. BlueZ comes with the image (prep-trixie);
# BT_INSTALL=1 installs it on an older lab card instead of failing.
r() { echo "RESULT $1 $2 ${3:-}"; }
D0=$(dmesg | wc -l)
command -v bluetoothctl >/dev/null || { [ "${BT_INSTALL:-0}" = 1 ] && DEBIAN_FRONTEND=noninteractive apt-get install -y -q bluez >/dev/null 2>&1; }
command -v bluetoothctl >/dev/null && r bluez PASS "$(bluetoothctl --version)" || { r bluez FAIL "bluetoothctl missing"; exit 0; }
lsmod | grep -E '^(aic_btusb|btusb|bluetooth) ' || true
lsmod | grep -q '^aic_btusb ' || modprobe aic_btusb 2>&1
sleep 3
lsmod | grep -q '^aic_btusb ' && r bt_module PASS aic_btusb || r bt_module FAIL "aic_btusb not loaded"
ls /sys/class/bluetooth 2>/dev/null
[ -e /sys/class/bluetooth/hci0 ] && r hci0 PASS || { r hci0 FAIL; dmesg | tail -n +"$((D0 + 1))" | grep -iE 'blue|hci|aic' | tail -20; exit 0; }
systemctl start bluetooth 2>&1; sleep 2
bluetoothctl show 2>&1 | grep -E 'Controller|Name|Powered|Address' | head
bluetoothctl power on 2>&1 | tail -1
bluetoothctl show 2>&1 | grep -q 'Powered: yes' && r bt_power PASS || r bt_power FAIL
n=$(bluetoothctl --timeout 20 scan on 2>&1 | grep -c 'NEW.*Device')
echo "METRIC bt_scan_devices $n"
[ "$n" -gt 0 ] && r bt_scan PASS "$n devices in 20 s" || r bt_scan FAIL "no device in 20 s"
NEW=$(dmesg | tail -n +"$((D0 + 1))" | grep -iE 'oops|BUG:|call trace|unable to handle')
[ -z "$NEW" ] && r bt_dmesg PASS || { echo "$NEW"; r bt_dmesg FAIL; }
