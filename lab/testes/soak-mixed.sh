#!/bin/sh
# Runs ON THE BOARD. 24 h mixed-load soak of the release kernel (#55; DOD-STAB-01, STAB-02, STAB-04,
# the Wi-Fi share of WIFI-02 and the storage share of STOR-01).
# Background load for the whole run:
#   - stress-ng --cpu N --vm 2 --vm-bytes 50%;
#   - fio write+verify loops on the root card (and on FIO_USB_DIR, a mounted USB disk, if set);
#   - Wi-Fi traffic: iperf3 server on the wlan0 address; the line "IPERF_SERVIDOR <ip> <s>" makes
#     the VM runner (run-sem-tx.sh / run-seguro.sh) run the client for s seconds each way, so the
#     radio carries iperf3 load the whole soak (board = server: the VM firewall, finding 0008);
#   - temperature of every thermal zone every 60 s (millidegrees) in TEMP_CSV and as TEMP lines.
# Foreground: iperf3 --bidir to IPERF_SERVER on eth0 in CHUNK-second chunks (as eth-soak.sh), with
# Ethernet error/drop counters, carrier_changes and GMAC dmesg checked from start to end.
# A hang is detected by the runner (heartbeat on the serial), not here.
# Settings (env or /root/a733-testes/soak-mixed.conf): SOAK_SECONDS (86400), CHUNK (600), IF (eth0),
# CPU_WORKERS (nproc), FIO_USB_DIR (a mounted USB disk: REQUIRED by STAB-01),
# WIFI_MIN_MBPS (10, average over the soak), TEMP_CSV (/root/a733-testes/soak-temps.csv),
# TEMP_LIMIT_MC (83800 = 83.8 C, BSP peak under CPU load, finding 0010).
# Usage on the VM (with the serial): ENTRY=<n> lab/run-sem-tx.sh soak-mixed 90000
D=$(dirname "$0"); [ -f "$D/soak-mixed.conf" ] && . "$D/soak-mixed.conf"
IF=${IF:-eth0}; DUR=${SOAK_SECONDS:-86400}; CH=${CHUNK:-600}; S=${IPERF_SERVER:?IPERF_SERVER}
NCPU=${CPU_WORKERS:-$(nproc)}; CSV=${TEMP_CSV:-/root/a733-testes/soak-temps.csv}; TLIM=${TEMP_LIMIT_MC:-83800}
WMIN=${WIFI_MIN_MBPS:-10}
ST=/sys/class/net/$IF/statistics
r() { echo "RESULT $1 $2 ${3:-}"; }
for t in stress-ng fio iperf3; do command -v $t >/dev/null || { r tools FAIL "missing $t"; exit 1; }; done
CNT="rx_errors tx_errors rx_dropped tx_dropped rx_crc_errors rx_frame_errors rx_fifo_errors tx_fifo_errors rx_over_errors rx_missed_errors tx_carrier_errors tx_aborted_errors collisions"
snap() { for c in $CNT; do echo "$c $(cat "$ST/$c" 2>/dev/null || echo 0)"; done; }
ethdmesg() { dmesg | grep -iE 'dwmac|stmmac|eth0' | grep -ciE 'err|fail|timeout|tx queue|watchdog|link is down'; }
bad_dmesg() { dmesg | grep -ciE 'oops|panic|BUG:|Unable to handle|watchdog: |hung_task|soft lockup|rcu.*stall|critical temperature|Out of memory|oom-kill'; }
temps() { t=""; for z in /sys/class/thermal/thermal_zone*/temp; do [ -r "$z" ] && t="$t $(cat "$z")"; done; echo "$t"; }  # millidegrees

PIDS=""
# SIGTERM: background subshells of a non-interactive sh ignore SIGINT.
cleanup() { for p in $PIDS; do kill "$p" 2>/dev/null; done
            pkill -f 'fio --name=soak' 2>/dev/null; pkill -f 'iperf3 -s -B' 2>/dev/null
            [ -n "${WIP:-}" ] && { ip rule del from "$WIP" lookup 91 2>/dev/null; ip route flush table 91 2>/dev/null; }; }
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
rm -f /tmp/mix-fio-*.count
fioloop /var/tmp/a733-soak sd & PIDS="$PIDS $!"
[ -n "${FIO_USB_DIR:-}" ] && { fioloop "$FIO_USB_DIR/a733-soak" usb & PIDS="$PIDS $!"; }
WIP=""; W0=0
if [ -d /sys/class/net/wlan0 ]; then
    WIP=$(ip -4 -o addr show dev wlan0 | awk '{split($4, a, "/"); print a[1]; exit}')
    GW=$(ip -4 route show dev wlan0 default 2>/dev/null | awk '{print $3; exit}')
fi
if [ -n "$WIP" ]; then
    # Replies from the wlan0 address leave through wlan0 (same as wifi-bsp.sh).
    ip rule add from "$WIP" lookup 91 2>/dev/null; ip route replace default via "$GW" dev wlan0 table 91
    iperf3 -s -B "$WIP" > /tmp/mix-wifi.txt 2>&1 & PIDS="$PIDS $!"
    sleep 1; echo "IPERF_SERVIDOR $WIP $((DUR / 2))"
    W0=$(( $(cat /sys/class/net/wlan0/statistics/rx_bytes) + $(cat /sys/class/net/wlan0/statistics/tx_bytes) ))
    WCC0=$(cat /sys/class/net/wlan0/carrier_changes)
else
    echo "WIFI none (no wlan0 address): the Wi-Fi share of the soak is NOT exercised"
fi
echo "uptime_s,temps_mC" > "$CSV"
( while :; do echo "$(cut -d' ' -f1 /proc/uptime),$(temps | tr ' ' ';')" >> "$CSV"
           echo "TEMP $(cut -d' ' -f1 /proc/uptime)$(temps)"; sleep 60; done ) & PIDS="$PIDS $!"

END=$(( $(cut -d. -f1 /proc/uptime) + DUR )); n=0; bad=0; tmax=0; txmin=99999; rxmin=99999
while [ "$(cut -d. -f1 /proc/uptime)" -lt "$END" ]; do
    n=$((n + 1))
    o=$(iperf3 -c "$S" --bidir -t "$CH" -f m --connect-timeout 5000 2>&1)
    tx=$(echo "$o" | awk '/\[TX-C\].*receiver/ {print int($(NF-2))}' | tail -n1)
    rx=$(echo "$o" | awk '/\[RX-C\].*receiver/ {print int($(NF-2))}' | tail -n1)
    tt=$(temps)
    if [ -z "$tx" ] || [ -z "$rx" ]; then bad=$((bad + 1)); echo "CHUNK $n iperf_fail $(echo "$o" | tail -n2 | tr '\n' ' ')"; sleep 10; continue; fi
    [ "$tx" -lt "$txmin" ] && txmin=$tx; [ "$rx" -lt "$rxmin" ] && rxmin=$rx
    echo "CHUNK $n up=$(cut -d' ' -f1 /proc/uptime) tx=$tx rx=$rx Mbit/s carrier_changes=$(cat /sys/class/net/$IF/carrier_changes) fio_sd=$(cat /tmp/mix-fio-sd.count 2>/dev/null) temp_C=$tt"
done

kill -0 "$SPID" 2>/dev/null && kill "$SPID"; wait "$SPID" 2>/dev/null; SRC=$?
cleanup; trap - EXIT
snap > /tmp/mix-c1; CC1=$(cat /sys/class/net/$IF/carrier_changes); DM1=$(ethdmesg); BD1=$(bad_dmesg)
# Temperature peak from every 60 s sample (millidegrees), not only at the chunk ends.
tmax=$(awk -F, 'NR > 1 {n = split($2, v, ";"); for (i = 1; i <= n; i++) if (v[i] != "" && v[i] + 0 > m) m = v[i] + 0} END {print m + 0}' "$CSV")
echo "METRIC chunks $n"; echo "METRIC chunks_failed $bad"; echo "METRIC temp_max_mC $tmax"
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
[ -n "${FIO_USB_DIR:-}" ] || r fio_verify_usb FAIL "FIO_USB_DIR not set (STAB-01 needs a USB disk)"
for tag in sd usb; do
    [ "$tag" = usb ] && [ -z "${FIO_USB_DIR:-}" ] && continue
    # A loop that never completed (slow disk, short run) is a FAIL, not a silent skip.
    [ -f /tmp/mix-fio-$tag.count ] || { r "fio_verify_$tag" FAIL "no completed loop"; continue; }
    # shellcheck disable=SC2046
    set -- $(cat /tmp/mix-fio-$tag.count)
    [ "${2:-1}" = 0 ] && r "fio_verify_$tag" PASS "$1 loops" || r "fio_verify_$tag" FAIL "${2} of ${1} loops"
done
[ "$tmax" -gt 0 ] && [ "$tmax" -le "$TLIM" ] && r temp_peak PASS "$tmax mC <= $TLIM" || r temp_peak FAIL "$tmax mC (limit $TLIM)"
if [ -n "$WIP" ]; then
    W1=$(( $(cat /sys/class/net/wlan0/statistics/rx_bytes) + $(cat /sys/class/net/wlan0/statistics/tx_bytes) ))
    WAVG=$(( (W1 - W0) * 8 / DUR / 1000000 )); WCC1=$(cat /sys/class/net/wlan0/carrier_changes)
    echo "METRIC wifi_avg $WAVG Mbit/s"
    [ "$WAVG" -ge "$WMIN" ] && r wifi_load PASS "$WAVG Mbit/s average" || r wifi_load FAIL "$WAVG Mbit/s average < $WMIN"
    [ "$WCC1" = "$WCC0" ] && r wifi_link PASS || r wifi_link FAIL "carrier_changes $WCC0 -> $WCC1"
else
    r wifi_load FAIL "no wlan0 address (STAB-01 needs Wi-Fi traffic)"
fi
rm -rf /var/tmp/a733-soak ${FIO_USB_DIR:+"$FIO_USB_DIR/a733-soak"}
echo "SOAK_DONE"
