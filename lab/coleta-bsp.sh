#!/bin/sh
set -u
O=/root/m1-bsp; rm -rf $O; mkdir -p $O; cd $O || exit 1
mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug
{ date -u; uname -a; cat /proc/cmdline; cat /etc/os-release | head -3; } > 00-versao.txt
dmesg > 01-dmesg.txt
ethtool eth0 > 02-ethtool.txt 2>&1
ethtool -S eth0 > 03-ethtool-S.txt 2>&1
ethtool -i eth0 > 04-ethtool-i.txt 2>&1
ethtool -d eth0 > 05-ethtool-d.txt 2>&1
ethtool --show-eee eth0 > 06-ethtool-eee.txt 2>&1
cat /sys/kernel/debug/clk/clk_summary > 10-clk_summary.txt 2>&1
for n in /proc/device-tree/soc*/ethernet@* /proc/device-tree/ethernet@*; do
  [ -d "$n" ] || continue
  echo "== $n"; for f in $(find "$n" -type f | sort); do printf '%s: ' "${f#$n/}"; if tr -d '\0' < "$f" | grep -q '[^[:print:]]'; then hexdump -ve '1/1 "%02x "' "$f"; echo; else tr '\0' ' ' < "$f"; echo; fi; done
done > 20-dt-ethernet.txt 2>&1
dtc -I fs -O dts /proc/device-tree > 21-dt-completo.dts 2>/dev/null || echo "dtc ausente" > 21-dt-completo.dts
for p in /sys/bus/mdio_bus/devices/*; do echo "== $p"; for f in phy_id phy_interface phy_has_fixups; do [ -e $p/$f ] && echo "$f: $(cat $p/$f)"; done; readlink -f $p/driver; done > 30-mdio-phy.txt 2>&1
cat /proc/interrupts > 40-interrupts.txt
cat /proc/iomem > 41-iomem.txt
lsmod > 42-lsmod.txt
ip -d addr > 43-ip.txt; ip -s link show eth0 >> 43-ip.txt
cat /sys/kernel/debug/pinctrl/*/pinmux-pins > 44-pinmux.txt 2>&1
cat /sys/kernel/debug/regulator/regulator_summary > 45-regulator_summary.txt 2>&1
(zcat /proc/config.gz 2>/dev/null || cat "/boot/config-$(uname -r)") > 50-config.txt 2>&1
grep -iE 'stmmac|gmac|eth|mdio|phy|rgmii' 01-dmesg.txt > 51-dmesg-eth.txt
ls -la; echo COLETA_OK
