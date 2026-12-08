#!/bin/sh
# Runs ON THE BOARD (trixie). DOD-WIFI-04: the per-installation country of the AIC8800 driver, set
# as docs/user-guide.md ("Wi-Fi") says, a modprobe.d file with country_code read at boot.
# Two runs, each on a fresh boot (reloading the driver by hand leaves the chip without firmware):
#   lab/run.sh --profile trixie out wifi-country-set   writes the file (WIFI_COUNTRY, default BR);
#   lab/run.sh --profile trixie out wifi-country       `iw reg get` must show the country; the file is
#   then removed, so the lab card keeps no country (no driver default, finding 0012).
r() { echo "RESULT $1 $2 ${3:-}"; }
C=${WIFI_COUNTRY:-BR}; F=/etc/modprobe.d/aic8800-country.conf
[ -f $F ] || { r wifi_country FAIL "no $F (run the set step first)"; exit 0; }
cat $F; cat /sys/module/aic8800_fdrv/parameters/country_code 2>/dev/null
iw reg get 2>&1 | grep -E '^(global|phy|country)'
iw reg get 2>/dev/null | grep -q "country $C" && r wifi_country PASS "iw reg get shows country $C" || r wifi_country FAIL "country $C not shown"
dmesg | grep -i "regulatory rules" | tail -2
rm -f $F; sync
