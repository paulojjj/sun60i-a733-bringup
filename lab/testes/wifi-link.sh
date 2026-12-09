#!/bin/sh
# Runs ON THE BOARD after every boot of a campaign (#54, DOD-WIFI-01): wlan0 exists and is associated
# (NetworkManager, WPA2, 5 GHz) with an IPv4 address. Waits up to WIFI_WAIT seconds (60) after boot.
W=${WIFI_IF:-wlan0}; T=${WIFI_WAIT:-60}
r() { echo "RESULT $1 $2 ${3:-}"; }
# wlan0 appears only after the AIC8800 firmware load and USB re-enumeration (8d80 -> 8d81) and the
# fdrv probe: wait for it within the same limit (it failed when checked right after login, r8 campaign).
p=0; while [ ! -d /sys/class/net/$W ] && [ $p -lt "$T" ]; do sleep 1; p=$((p + 1)); done
echo "METRIC wifi_present_s $p s"
[ -d /sys/class/net/$W ] || { r wifi_present FAIL "no $W after ${T}s"; exit 1; }
r wifi_present PASS
i=0; while [ $i -lt "$T" ]; do iw dev "$W" link 2>/dev/null | grep -q '^Connected' && break; sleep 2; i=$((i + 2)); done
L=$(iw dev "$W" link 2>/dev/null)
echo "$L" | sed 's/^/IW /'
F=$(echo "$L" | awk '/freq:/ {print int($2)}')
# DHCP finishes after the association: wait for the address too, within the same limit.
while [ $i -lt "$T" ]; do ip -4 -o addr show dev "$W" | grep -q inet && break; sleep 2; i=$((i + 2)); done
IP=$(ip -4 -o addr show dev "$W" | awk '{print $4; exit}')
echo "METRIC wifi_ready_s $i s"
echo "METRIC wifi_freq ${F:-0} MHz"
echo "$L" | grep -q '^Connected' && r wifi_associated PASS "$(echo "$L" | awk '/SSID:/ {print $2}')" || r wifi_associated FAIL "not associated after ${T}s"
[ "${F:-0}" -ge 5000 ] && r wifi_5ghz PASS "$F MHz" || r wifi_5ghz FAIL "${F:-none} MHz"
[ -n "$IP" ] && r wifi_ipv4 PASS "$IP" || r wifi_ipv4 FAIL "no IPv4 on $W"
