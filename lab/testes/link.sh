#!/bin/sh
# Runs ON THE BOARD. Quick per-boot check of the onboard Ethernet link (no traffic).
IF=${IF:-eth0}
r() { echo "RESULT $1 $2 ${3:-}"; }
ip link set "$IF" up 2>/dev/null
i=0; while [ "$i" -lt 15 ] && [ "$(cat /sys/class/net/$IF/carrier 2>/dev/null)" != "1" ]; do sleep 1; i=$((i+1)); done
SPEED=$(cat /sys/class/net/$IF/speed 2>/dev/null); DUP=$(cat /sys/class/net/$IF/duplex 2>/dev/null)
echo "METRIC link_up_s $i s"
[ "$SPEED" = "1000" ] && [ "$DUP" = "full" ] && r link_1000_full PASS || r link_1000_full FAIL "$SPEED/$DUP"
dmesg | grep -iE "dwmac|stmmac|eth0" | grep -iE "err|fail|timeout|tx queue" | sed 's/^/DMESG_ETH /'
N=$(dmesg | grep -iE "dwmac|stmmac|eth0" | grep -ciE "err|fail|timeout|tx queue")
echo "METRIC eth_dmesg_errors $N"
[ "$N" -eq 0 ] && r eth_dmesg_clean PASS || r eth_dmesg_clean FAIL "$N"
exit 0
