#!/bin/sh
# Roda NA PLACA. Testa a Ethernet onboard. Requer IPERF_SERVER (VM com `iperf3 -s`).
IF=${IF:-eth0}
SECS=${IPERF_SECONDS:-30}
r() { echo "RESULT $1 $2 ${3:-}"; }

echo "== dmesg (rede)"
dmesg | grep -iE "stmmac|dwmac|gmac|emac|eth0|phy" | tail -n 40 | sed 's/^/DMESG /'

if ! ip link show "$IF" >/dev/null 2>&1; then r iface FAIL "$IF não existe"; exit 0; fi
r iface PASS "$IF"
ip link set "$IF" up

i=0; while [ "$i" -lt 15 ] && [ "$(cat /sys/class/net/$IF/carrier 2>/dev/null)" != "1" ]; do sleep 1; i=$((i+1)); done
[ "$(cat /sys/class/net/$IF/carrier 2>/dev/null)" = "1" ] && r carrier PASS || { r carrier FAIL; exit 0; }

SPEED=$(cat /sys/class/net/$IF/speed 2>/dev/null); DUP=$(cat /sys/class/net/$IF/duplex 2>/dev/null)
echo "METRIC link_speed $SPEED Mb/s"
[ "$SPEED" = "1000" ] && [ "$DUP" = "full" ] && r link_1000_full PASS || r link_1000_full FAIL "$SPEED/$DUP"

command -v ethtool >/dev/null && ethtool "$IF" | sed 's/^/ETHTOOL /'

i=0; while [ "$i" -lt 30 ] && ! ip -4 addr show "$IF" | grep -q inet; do sleep 1; i=$((i+1)); done
ip -4 addr show "$IF" | grep -q inet && r ipv4 PASS "$(ip -4 -o addr show "$IF" | awk '{print $4}')" || { r ipv4 FAIL; exit 0; }

if [ -n "${IPERF_SERVER:-}" ]; then
    LOSS=$(ping -I "$IF" -c 20 -i 0.2 "$IPERF_SERVER" | awk -F', ' '/packet loss/ {print $3}' | cut -d% -f1)
    echo "METRIC ping_loss ${LOSS:-100} %"
    [ "${LOSS:-100}" = "0" ] && r ping PASS || r ping FAIL "perda ${LOSS:-100}%"

    if command -v iperf3 >/dev/null; then
        TX=$(iperf3 -c "$IPERF_SERVER" -t "$SECS" -J 2>/dev/null | awk -F':[ \t]*' '/"bits_per_second"/ {v=$2} END {gsub(/[ ,]/,"",v); printf "%d", v/1e6}')
        RX=$(iperf3 -c "$IPERF_SERVER" -t "$SECS" -R -J 2>/dev/null | awk -F':[ \t]*' '/"bits_per_second"/ {v=$2} END {gsub(/[ ,]/,"",v); printf "%d", v/1e6}')
        echo "METRIC iperf_tx ${TX:-0} Mbit/s"; echo "METRIC iperf_rx ${RX:-0} Mbit/s"
        [ "${TX:-0}" -ge 900 ] && r iperf_tx_900 PASS "$TX" || r iperf_tx_900 FAIL "${TX:-0}"
        [ "${RX:-0}" -ge 900 ] && r iperf_rx_900 PASS "$RX" || r iperf_rx_900 FAIL "${RX:-0}"
    else
        r iperf3 FAIL "iperf3 não instalado na placa"
    fi
else
    r iperf_server FAIL "IPERF_SERVER não definido"
fi

ERR=$(ip -s link show "$IF" | awk '/RX:|TX:/ {getline; e+=$3} END {print e+0}')
echo "METRIC if_errors $ERR"
[ "$ERR" -eq 0 ] && r if_errors PASS || r if_errors FAIL "$ERR"
exit 0
