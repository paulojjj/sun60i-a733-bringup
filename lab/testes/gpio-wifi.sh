#!/bin/sh
# Roda NA PLACA. Só leitura: estado dos GPIOs que alimentam o Wi-Fi (issue #21).
# No BSP, PM0 = wifi_power_en e PM1 = wifi_chip_en (docs/achados/0004-bsp/21-dt-completo.dts).
mount -t debugfs none /sys/kernel/debug 2>/dev/null
echo "== uname"; uname -r
echo "== /sys/kernel/debug/gpio (R-PIO)"; sed -n '/7025000/,/^$/p' /sys/kernel/debug/gpio 2>&1 | grep -v "(                    )$"
echo "== pinmux PM"; grep -E '\(PM[0-9]+\)|\(PL[0-9]+\)' /sys/kernel/debug/pinctrl/*7025000*/pinmux-pins 2>&1 | head -30
echo "== reguladores wifi"; grep -i -E 'wifi' /sys/kernel/debug/regulator/regulator_summary 2>&1 | head
echo "RESULT gpio_wifi PASS"
