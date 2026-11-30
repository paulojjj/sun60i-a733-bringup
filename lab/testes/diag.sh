#!/bin/sh
# Roda NA PLACA. Diagnóstico (sem PASS/FAIL): clocks do gmac, eldo1, PH16, PHYs no MDIO.
D=/sys/kernel/debug
mountpoint -q $D || mount -t debugfs none $D 2>/dev/null
echo "== clk"; grep -i -E 'gmac|25m' $D/clk/clk_summary 2>/dev/null
echo "== regulador eldo1"; grep -i -E 'eldo1|lpddr5' $D/regulator/regulator_summary 2>/dev/null
echo "== gpio PH16"; grep -i -E 'PH16|gpio-23[0-9] ' $D/gpio 2>/dev/null | head -5
echo "== mdio"; ls /sys/bus/mdio_bus/devices/ 2>/dev/null
for p in /sys/bus/mdio_bus/devices/*; do [ -e "$p/phy_id" ] && echo "$p phy_id=$(cat "$p/phy_id") driver=$(basename "$(readlink "$p/driver")" 2>/dev/null)"; done
ip -br link 2>/dev/null
