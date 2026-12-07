#!/bin/sh
# Runs ON THE BOARD. Long bidirectional Ethernet load (issue #20: 24 h with tx-internal-delay-ps = 2160).
# Repeats `iperf3 --bidir` in chunks against IPERF_SERVER (the VM, `iperf3 -s`) and checks, from start
# to end: error/drop counters, carrier changes, new stmmac/dwmac errors in dmesg; logs temperature.
# Settings (env or /root/a733-testes/eth-soak.conf): SOAK_SECONDS (86400), CHUNK (600), IF (eth0).
# Usage on the VM: ENTRY=2 lab/run-sem-tx.sh eth-soak 90000
D=$(dirname "$0"); [ -f "$D/eth-soak.conf" ] && . "$D/eth-soak.conf"
IF=${IF:-eth0}; DUR=${SOAK_SECONDS:-86400}; CH=${CHUNK:-600}; S=${IPERF_SERVER:?IPERF_SERVER}
ST=/sys/class/net/$IF/statistics
CNT="rx_errors tx_errors rx_dropped tx_dropped rx_crc_errors rx_frame_errors rx_fifo_errors tx_fifo_errors rx_over_errors rx_missed_errors tx_carrier_errors tx_aborted_errors collisions"
r() { echo "RESULT $1 $2 ${3:-}"; }
snap() { for c in $CNT; do echo "$c $(cat "$ST/$c" 2>/dev/null || echo 0)"; done
         ethtool -S "$IF" 2>/dev/null | grep -iE 'err|drop|fail|overflow|underflow|timeout|missed|crc|collision' | tr -d ' ' | tr ':' ' '; }
ethdmesg() { dmesg | grep -iE 'dwmac|stmmac|eth0' | grep -ciE 'err|fail|timeout|tx queue|watchdog|link is down'; }
temps() { t=""; for z in /sys/class/thermal/thermal_zone*/temp; do [ -r "$z" ] && t="$t $(( $(cat "$z") / 1000 ))"; done; echo "$t"; }

N=$(find -L /sys/firmware/devicetree/base -type d -name 'ethernet@4500000' 2>/dev/null | head -n1)
dly() { od -An -tu1 "$N/$1" 2>/dev/null | awk '{for (i = 1; i <= NF; i++) v = v * 256 + $i} END {print v + 0}'; }
echo "== soak $IF -> $S: ${DUR}s in ${CH}s chunks, $(uname -r), DT $N: tx-internal-delay-ps $(dly tx-internal-delay-ps), rx-internal-delay-ps $(dly rx-internal-delay-ps)"
# Wi-Fi state (the AIC8800 is the prime suspect of the 4h41 freeze of 2026-12-01; finding 0008: its TX corrupts DRAM)
echo "WIFI modules=$(lsmod | grep -cE '^aic') ifaces=$(ls /sys/class/ieee80211 2>/dev/null | tr '\n' ' ') cmdline_blacklist=$(tr ' ' '\n' < /proc/cmdline | grep '^module_blacklist=' || echo none)"
snap > /tmp/soak-c0; CC0=$(cat /sys/class/net/$IF/carrier_changes); DM0=$(ethdmesg)
END=$(( $(cut -d. -f1 /proc/uptime) + DUR )); n=0; bad=0; tmax=0; txmin=99999; rxmin=99999; txs=0; rxs=0
while [ "$(cut -d. -f1 /proc/uptime)" -lt "$END" ]; do
    n=$((n + 1))
    o=$(iperf3 -c "$S" --bidir -t "$CH" -f m --connect-timeout 5000 2>&1)
    tx=$(echo "$o" | awk '/\[TX-C\].*receiver/ {print int($(NF-2))}' | tail -n1)
    rx=$(echo "$o" | awk '/\[RX-C\].*receiver/ {print int($(NF-2))}' | tail -n1)
    if [ -z "$tx" ] || [ -z "$rx" ]; then bad=$((bad + 1)); echo "CHUNK $n iperf_fail $(echo "$o" | tail -n2 | tr '\n' ' ')"; sleep 10; continue; fi
    [ "$tx" -lt "$txmin" ] && txmin=$tx; [ "$rx" -lt "$rxmin" ] && rxmin=$rx; txs=$((txs + tx)); rxs=$((rxs + rx))
    tt=$(temps); for v in $tt; do [ "$v" -gt "$tmax" ] && tmax=$v; done
    echo "CHUNK $n up=$(cut -d' ' -f1 /proc/uptime) tx=$tx rx=$rx Mbit/s carrier_changes=$(cat /sys/class/net/$IF/carrier_changes) rx_err=$(cat $ST/rx_errors) tx_err=$(cat $ST/tx_errors) temp_C=$tt"
done
snap > /tmp/soak-c1; CC1=$(cat /sys/class/net/$IF/carrier_changes); DM1=$(ethdmesg)
ok=$((n - bad))
echo "METRIC chunks $n"; echo "METRIC chunks_failed $bad"; echo "METRIC temp_max $tmax C"
[ "$ok" -gt 0 ] && { echo "METRIC iperf_bidir_tx_min $txmin Mbit/s"; echo "METRIC iperf_bidir_rx_min $rxmin Mbit/s"
                     echo "METRIC iperf_bidir_tx_avg $((txs / ok)) Mbit/s"; echo "METRIC iperf_bidir_rx_avg $((rxs / ok)) Mbit/s"; }
DELTA=$(awk 'NR==FNR {a[$1]=$2; next} ($2 - a[$1]) != 0 {printf "%s+%d ", $1, $2 - a[$1]}' /tmp/soak-c0 /tmp/soak-c1)
[ -z "$DELTA" ] && r error_counters PASS || r error_counters FAIL "$DELTA"
[ "$CC1" = "$CC0" ] && r link_drops PASS "carrier_changes $CC0" || r link_drops FAIL "carrier_changes $CC0 -> $CC1"
[ "$DM1" = "$DM0" ] && r eth_dmesg_clean PASS || r eth_dmesg_clean FAIL "$((DM1 - DM0)) new"
dmesg | grep -iE 'dwmac|stmmac|eth0' | tail -n 20 | sed 's/^/DMESG_ETH /'
[ "$bad" -eq 0 ] && [ "$ok" -gt 0 ] && r iperf_chunks PASS "$n" || r iperf_chunks FAIL "$bad of $n failed"
echo "SOAK_DONE"
