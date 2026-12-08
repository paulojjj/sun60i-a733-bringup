#!/bin/sh
# Runs ON THE BOARD (trixie). First step of DOD-WIFI-04 (see wifi-country.sh): write the country file
# of docs/user-guide.md ("Wi-Fi"); the driver reads it on the next boot.
C=${WIFI_COUNTRY:-BR}; F=/etc/modprobe.d/aic8800-country.conf
echo "options aic8800_fdrv country_code=$C" > $F; sync
echo "RESULT wifi_country_set PASS $(cat $F)"
