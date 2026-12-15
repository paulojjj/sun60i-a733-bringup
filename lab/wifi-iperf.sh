#!/bin/bash
# Runs ON THE VM right after the board's wifi-link test (#193). The lab firewall only lets the
# 10.1.50.0/24 side open connections to the Wi-Fi network, so the board is the iperf3 server and the
# VM is the client (normal = board receives, -R = board sends).
# Usage: wifi-iperf.sh <board ssh host>   (the board must already have an IPv4 address on wlan0)
# Env: WIFI_IF (wlan0), WIFI_IPERF_SECONDS (10), WIFI_RX_FLOOR (50), WIFI_TX_FLOOR (100) in Mbit/s.
# Floors (finding 0031): r13 and the vendor kernel both gave TCP RX 79-161 / TX 212-223 in the same
# session; the floors only catch real breakage (USB at full speed, 2.4 GHz/20 MHz fallback, stalls).
H=$1; W=${WIFI_IF:-wlan0}; S=${WIFI_IPERF_SECONDS:-10}
RXF=${WIFI_RX_FLOOR:-50}; TXF=${WIFI_TX_FLOOR:-100}
SSH="ssh ${SSH_OPTS:--o BatchMode=yes -o ConnectTimeout=10} root@$H"
r() { echo "RESULT $1 $2 ${3:-}"; }
command -v iperf3 >/dev/null || { r wifi_iperf FAIL "no iperf3 on the VM"; exit 0; }
IP=$($SSH "ip -4 -o addr show dev $W | awk '{print \$4; exit}' | cut -d/ -f1")
GW=$($SSH "ip -4 route show dev $W | awk '/default/ {print \$3; exit}'")
[ -n "$IP" ] && [ -n "$GW" ] || { r wifi_iperf FAIL "no IPv4/gateway on $W"; exit 0; }
# The board is also on 10.1.50.0/24 through eth0: without this rule it answers the VM over the cable,
# the firewall sees half of the connection and drops it. Replies from the Wi-Fi address leave by Wi-Fi.
cleanup() { $SSH "pkill -x iperf3; ip rule del from $IP lookup 91; ip route flush table 91" 2>/dev/null; }
trap 'cleanup; exit 130' INT TERM
$SSH "ip rule del from $IP lookup 91 2>/dev/null; ip rule add from $IP lookup 91 &&
      ip route replace default via $GW dev $W table 91 && iperf3 -s -B $IP -D"
sleep 1
run() {  # $1 = '' (board receives) or -R (board sends); one retry, since a run sometimes fails to start
    local v _
    for _ in 1 2; do
        v=$(timeout $((S + 20)) iperf3 -c "$IP" -t "$S" -f m $1 2>/dev/null | awk '/receiver/ {print int($7)}')
        [ -n "$v" ] && { echo "$v"; return; }
        sleep 2
    done
    echo 0
}
RX=$(run ""); sleep 2; TX=$(run -R)   # 2 s: the one-client server is still closing (finding 0022)
trap - INT TERM
$SSH "iw dev $W link | grep -E 'freq|signal|bitrate' | sed 's/^\s*/IW /'"; cleanup
echo "METRIC wifi_iperf_rx $RX Mbit/s"
echo "METRIC wifi_iperf_tx $TX Mbit/s"
[ "$RX" -ge "$RXF" ] && r wifi_rx_floor PASS "$RX >= $RXF Mbit/s" || r wifi_rx_floor FAIL "$RX < $RXF Mbit/s"
[ "$TX" -ge "$TXF" ] && r wifi_tx_floor PASS "$TX >= $TXF Mbit/s" || r wifi_tx_floor FAIL "$TX < $TXF Mbit/s"
