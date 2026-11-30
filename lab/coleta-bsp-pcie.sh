#!/bin/sh
set -u
O=/root/m1-bsp-pcie; rm -rf $O; mkdir -p $O; cd $O || exit 1
mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug
{ date -u; uname -a; } > 00-versao.txt
command -v lspci >/dev/null || echo "lspci ausente" > 01-lspci.txt
lspci -nn > 01-lspci.txt 2>&1; lspci -vvv -nn > 02-lspci-vvv.txt 2>&1; lspci -t > 03-lspci-tree.txt 2>&1
ls -la /sys/bus/pci/devices/ > 04-sys-pci.txt 2>&1
for d in /sys/bus/pci/devices/*; do echo "== $d"; for f in vendor device class current_link_speed current_link_width max_link_speed max_link_width; do [ -e $d/$f ] && echo "$f: $(cat $d/$f)"; done; done >> 04-sys-pci.txt 2>&1
ls -l /dev/nvme* > 05-nvme.txt 2>&1; lsblk -o NAME,SIZE,MODEL,TRAN > 06-lsblk.txt 2>&1
dmesg | grep -iE 'pci|pcie|nvme|combophy|serdes|phy.*6c00000|6000000' > 10-dmesg-pcie.txt
# shellcheck disable=SC2044  # nomes do /proc/device-tree não têm espaço
for n in $(find /proc/device-tree -maxdepth 2 -type d \( -name 'pcie@*' -o -name 'serdes*' -o -name '*combophy*' -o -name 'phy@6c*' \)); do
  echo "== $n"; for f in $(find "$n" -type f | sort); do printf '%s: ' "${f#$n/}"; hexdump -ve '1/1 "%02x "' "$f" | head -c 600; printf '   |%s|\n' "$(tr '\0' ' ' < "$f" | tr -cd '[:print:]' | head -c 200)"; done
done > 20-dt-pcie.txt 2>&1
grep -iE 'pcie|serdes|combo' /sys/kernel/debug/clk/clk_summary > 30-clk-pcie.txt 2>&1
grep -iE 'pcie|serdes' /proc/interrupts > 31-irq-pcie.txt 2>&1
grep -iE 'pcie|serdes|6000000|6c00000' /proc/iomem > 32-iomem-pcie.txt 2>&1
grep -iE 'pcie|serdes|combophy|6000000' /sys/kernel/debug/regulator/regulator_summary > 33-reg-pcie.txt 2>&1
grep -iE '6000000|pcie|serdes' /sys/kernel/debug/pinctrl/*/pinmux-pins > 34-pinmux-pcie.txt 2>&1
grep -E 'CONFIG_(PCI|PCIE|NVME|PHY_SUN|AW_PCIE|SUNXI_PCIE|PCIE_SUN)[A-Z0-9_]*=' "/boot/config-$(uname -r)" > 40-config-pcie.txt 2>&1
ls -la; echo COLETA_OK
