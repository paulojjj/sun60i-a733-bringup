#!/bin/sh
# Runs ON THE BOARD. 24 h mixed-load soak of the release kernel (#55; DOD-STAB-01, STAB-02, STAB-04,
# the Wi-Fi share of WIFI-02 and the storage share of STOR-01).
# Background load for the whole run:
#   - stress-ng --cpu N --vm 2 --vm-bytes 50%;
#   - fio write+verify loops on the root card (and on FIO_USB_DIR, a mounted USB disk, if set);
#   - Wi-Fi traffic: WIFI_LOAD_CMD (default: ping -I wlan0 -s 1400 -i 0.05 to the wlan0 gateway);
#   - temperature of every thermal zone every 60 s in TEMP_CSV and as TEMP lines.
# Foreground: iperf3 --bidir to IPERF_SERVER on eth0 in CHUNK-second chunks (as eth-soak.sh), with
# Ethernet error/drop counters, carrier_changes and GMAC dmesg checked from start to end.
# A hang is detected by the runner (heartbeat on the serial), not here.
# Settings (env or /root/a733-testes/soak-mixed.conf): SOAK_SECONDS (86400), CHUNK (600), IF (eth0),
# CPU_WORKERS (nproc), FIO_USB_DIR, WIFI_LOAD_CMD, TEMP_CSV (/root/a733-testes/soak-temps.csv),
# TEMP_LIMIT_C (83.8 -> 83, BSP peak under CPU load, finding 0010).
# Usage on the VM (with the serial): ENTRY=<n> lab/run-sem-tx.sh soak-mixed 90000
D=$(dirname "$0"); [ -f "$D/soak-mixed.conf" ] && . "$D/soak-mixed.conf"
IF=${IF:-eth0}; DUR=${SOAK_SECONDS:-86400}; CH=${CHUNK:-600}; S=${IPERF_SERVER:?IPERF_SERVER}
NCPU=${CPU_WORKERS:-$(nproc)}; CSV=${TEMP_CSV:-/root/a733-testes/soak-temps.csv}; TLIM=${TEMP_LIMIT_C:-83}
ST=/sys/class/net/$IF/statistics
r() { echo "RESULT $1 $2 ${3:-}"; }
for t in stress-ng fio iperf3; do command -v $t >/dev/null || { r tools FAIL "missing $t"; exit 1; }; done
CNT="rx_errors tx_errors rx_dropped tx_dropped rx_crc_errors rx_frame_errors rx_fifo_errors tx_fifo_errors rx_over_errors rx_missed_errors tx_carrier_errors tx_aborted_errors collisions"
snap() { for c in $CNT; do echo "$c $(cat "$ST/$c" 2>/dev/null || echo 0)"; done; }
ethdmesg() { dmesg | grep -iE 'dwmac|stmmac|eth0' | grep -ciE 'err|fail|timeout|tx queue|watchdog|link is down'; }
bad_dmesg() { dmesg | grep -ciE 'oops|panic|BUG:|Unable to handle|watchdog: |hung_task|soft lockup|rcu.*stall|critical temperature'; }
temps() { t=""; for z in /sys/class/thermal/thermal_zone*/temp; do [ -r "$z" ] && t="$t $(( $(cat "$z") / 1000 ))"; done; echo "$t"; }

PIDS=""
# SIGINT first (ping prints its loss summary), then SIGTERM: background subshells of a
# non-interactive sh ignore SIGINT.
cleanup() { pkill -INT -x ping 2>/dev/null; sleep 1; for p in $PIDS; do kill "$p" 2>/dev/null; done
            pkill -f 'fio --name=soak' 2>/dev/null; }
trap cleanup EXIT INT TERM

echo "== soak-mixed ${DUR}s, chunks ${CH}s, $(uname -r), cpus=$NCPU, iperf -> $S, wifi: $(ls /sys/class/ieee80211 2>/dev/null | tr '\n' ' ')"
snap > /tmp/mix-c0; CC0=$(cat /sys/class/net/$IF/carrier_changes); DM0=$(ethdmesg); BD0=$(bad_dmesg)

stress-ng --cpu "$NCPU" --vm 2 --vm-bytes 50% --timeout "${DUR}s" --metrics-brief > /tmp/mix-stress.txt 2>&1 &
PIDS="$PIDS $!"; SPID=$!
fioloop() {  # dir tag
    mkdir -p "$1"; k=0; e=0
    while :; do
        k=$((k + 1))
        fio --name="soak-$2" --filename="$1/soak.dat" --rw=randwrite --bs=64k --size=512M \
            --ioengine=psync --direct=1 --verify=crc32c --verify_fatal=1 > /tmp/mix-fio-$2.last 2>&1 \
            || { e=$((e + 1)); echo "FIO_FAIL $2 loop $k $(tail -n2 /tmp/mix-fio-$2.last | tr '\n' ' ')"; }
        echo "$k $e" > /tmp/mix-fio-$2.count
    done
}
fioloop /var/tmp/a733-soak sd & PIDS="$PIDS $!"
[ -n "${FIO_USB_DIR:-}" ] && { fioloop "$FIO_USB_DIR/a733-soak" usb & PIDS="$PIDS $!"; }
if [ -d /sys/class/net/wlan0 ]; then
    GW=$(ip -4 route show dev wlan0 default 2>/dev/null | awk '{print $3; exit}')
    WCMD=${WIFI_LOAD_CMD:-"ping -I wlan0 -s 1400 -i 0.05 ${GW:-192.0.2.1}"}
    sh -c "$WCMD" > /tmp/mix-wifi.txt 2>&1 & PIDS="$PIDS $!"
else
    echo "WIFI none (no wlan0): the Wi-Fi share of the soak is NOT exercised"
fi
echo "uptime_s,temps_C" > "$CSV"
( while :; do echo "$(cut -d' ' -f1 /proc/uptime),$(temps | tr ' ' ';')" >> "$CSV"
           echo "TEMP $(cut -d' ' -f1 /proc/uptime)$(temps)"; sleep 60; done ) & PIDS="$PIDS $!"

END=$(( $(cut -d. -f1 /proc/uptime) + DUR )); n=0; bad=0; tmax=0; txmin=99999; rxmin=99999
while [ "$(cut -d. -f1 /proc/uptime)" -lt "$END" ]; do
    n=$((n + 1))
    o=$(iperf3 -c "$S" --bidir -t "$CH" -f m --connect-timeout 5000 2>&1)
    tx=$(echo "$o" | awk '/\[TX-C\].*receiver/ {print int($(NF-2))}' | tail -n1)
    rx=$(echo "$o" | awk '/\[RX-C\].*receiver/ {print int($(NF-2))}' | tail -n1)
    tt=$(temps); for v in $tt; do [ "$v" -gt "$tmax" ] && tmax=$v; done
    if [ -z "$tx" ] || [ -z "$rx" ]; then bad=$((bad + 1)); echo "CHUNK $n iperf_fail $(echo "$o" | tail -n2 | tr '\n' ' ')"; sleep 10; continue; fi
    [ "$tx" -lt "$txmin" ] && txmin=$tx; [ "$rx" -lt "$rxmin" ] && rxmin=$rx
    echo "CHUNK $n up=$(cut -d' ' -f1 /proc/uptime) tx=$tx rx=$rx Mbit/s carrier_changes=$(cat /sys/class/net/$IF/carrier_changes) fio_sd=$(cat /tmp/mix-fio-sd.count 2>/dev/null) temp_C=$tt"
done

kill -0 "$SPID" 2>/dev/null && kill "$SPID"; wait "$SPID" 2>/dev/null; SRC=$?
cleanup; trap - EXIT
snap > /tmp/mix-c1; CC1=$(cat /sys/class/net/$IF/carrier_changes); DM1=$(ethdmesg); BD1=$(bad_dmesg)
echo "METRIC chunks $n"; echo "METRIC chunks_failed $bad"; echo "METRIC temp_max $tmax C"
echo "METRIC iperf_bidir_tx_min $txmin Mbit/s"; echo "METRIC iperf_bidir_rx_min $rxmin Mbit/s"
grep -E 'cpu|vm' /tmp/mix-stress.txt | tail -n 4 | sed 's/^/STRESS /'
DELTA=$(awk 'NR==FNR {a[$1]=$2; next} ($2 - a[$1]) != 0 {printf "%s+%d ", $1, $2 - a[$1]}' /tmp/mix-c0 /tmp/mix-c1)
[ -z "$DELTA" ] && r eth_error_counters PASS || r eth_error_counters FAIL "$DELTA"
[ "$CC1" = "$CC0" ] && r eth_link_drops PASS "carrier_changes $CC0" || r eth_link_drops FAIL "carrier_changes $CC0 -> $CC1"
[ "$DM1" = "$DM0" ] && r eth_dmesg_clean PASS || r eth_dmesg_clean FAIL "$((DM1 - DM0)) new"
[ "$bad" -eq 0 ] && [ "$n" -gt 0 ] && r iperf_chunks PASS "$n" || r iperf_chunks FAIL "$bad of $n failed"
[ "$BD1" = "$BD0" ] && r no_oops_panic_lockup PASS || r no_oops_panic_lockup FAIL "$((BD1 - BD0)) new lines"
# stress-ng ends on its own timeout (0) or by our kill at the end (143); anything else is a failure.
case $SRC in 0|143) r stress_ng PASS ;; *) r stress_ng FAIL "rc=$SRC" ;; esac
for tag in sd usb; do
    [ -f /tmp/mix-fio-$tag.count ] || continue
    set -- $(cat /tmp/mix-fio-$tag.count)
    [ "${2:-1}" = 0 ] && r "fio_verify_$tag" PASS "$1 loops" || r "fio_verify_$tag" FAIL "${2} of ${1} loops"
done
[ "$tmax" -le "$TLIM" ] && r temp_peak PASS "${tmax} C <= $TLIM" || r temp_peak FAIL "${tmax} C > $TLIM"
[ -s /tmp/mix-wifi.txt ] && tail -n 2 /tmp/mix-wifi.txt | sed 's/^/WIFI /'
rm -rf /var/tmp/a733-soak ${FIO_USB_DIR:+"$FIO_USB_DIR/a733-soak"}
echo "SOAK_DONE"
