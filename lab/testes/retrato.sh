#!/bin/sh
# Retrato do hardware visto pelo kernel (plano 0001, Fase 0). SÓ LEITURA: não grava registradores,
# não muda reguladores nem GPIOs. A única ação é montar o debugfs se ele não estiver montado.
# Roda igual no BSP 5.15 e no mainline. Cada seção começa com "=== SECAO <nome>" para o
# comparador (lab/retrato-compara.py). A árvore carregada sai em base64 (FDT bruto do
# /sys/firmware/fdt, ou um tar de /proc/device-tree se ele não existir).
sec() { echo "=== SECAO $1"; }
mostra() { [ -r "$1" ] && cat "$1" 2>/dev/null || echo "(ausente: $1)"; }

sec info
uname -a; cat /proc/cmdline; cat /proc/device-tree/model 2>/dev/null; echo

grep -q ' /sys/kernel/debug ' /proc/mounts || mount -t debugfs none /sys/kernel/debug 2>/dev/null
D=/sys/kernel/debug

if [ -r /sys/firmware/fdt ]; then
    sec fdt-base64; base64 /sys/firmware/fdt
else
    sec dt-tar-base64; tar -C /proc -cf - device-tree 2>/dev/null | base64
fi
sec fim-base64

sec regulator_summary; mostra $D/regulator/regulator_summary
sec regulator_sysfs
for r in /sys/class/regulator/regulator.*; do
    printf '%s|' "$(cat $r/name 2>/dev/null)"
    for f in microvolts state status num_users type; do printf '%s=%s|' $f "$(cat $r/$f 2>/dev/null)"; done
    echo
done
sec clk_summary; mostra $D/clk/clk_summary
sec genpd; mostra $D/pm_genpd/pm_genpd_summary
sec gpio; mostra $D/gpio
for p in $D/pinctrl/*/; do
    [ -r "$p/pinmux-pins" ] || continue
    sec "pinmux $(basename "$p")"; mostra "$p/pinmux-pins"
    sec "pinconf $(basename "$p")"; mostra "$p/pinconf-pins"
done
sec pinctrl-handles; mostra $D/pinctrl/pinctrl-handles
sec interrupts; cat /proc/interrupts
sec iomem; cat /proc/iomem
sec drivers-platform
for d in /sys/bus/platform/devices/*; do
    drv=$(readlink "$d/driver" 2>/dev/null); echo "$(basename "$d") ${drv##*/}"
done
sec devices_deferred; mostra $D/devices_deferred
sec lsusb; lsusb 2>/dev/null; lsusb -t 2>/dev/null
sec lsmod; cat /proc/modules
sec dmesg-avisos; dmesg -l err,warn 2>/dev/null || dmesg | grep -iE 'error|fail|warn' | head -200
sec fim
echo "RESULT retrato PASS"
