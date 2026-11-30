#!/bin/sh
# shellcheck disable=SC2010  # BusyBox; nomes do sysfs sem espaço
# Roda NA PLACA (kernel de teste). Diagnóstico só de leitura do USB do A733 (issue #21):
# domínios de energia, clocks e resets ligados ao DWC3/u2phy, mensagens de USB. Não lê registradores.
mount -t debugfs none /sys/kernel/debug 2>/dev/null
echo "== uname"; uname -r
echo "== dmesg usb/dwc3/phy/pck"; dmesg | grep -i -E "dwc3|u2phy|usb|xhci|ehci|ohci|pck|genpd|6a00000|6b00000" | head -40
echo "== LAB (prints de diagnóstico do kernel)"; dmesg | grep -i -E "LAB:|dwc3|phy|usb|xhci|timed? ?out" | grep -v -E "LAB: CCU|usbcore: registered|ethernet|stmmac|mdio"
echo "== genpd"; cat /sys/kernel/debug/pm_genpd/pm_genpd_summary 2>&1 | head -40
echo "== clocks usb/otg/msi/serdes/pcie"; grep -i -E "usb|otg|msi|serdes|pcie|ppu|mbus" /sys/kernel/debug/clk/clk_summary 2>&1 | head -60
echo "== devices"; ls /sys/bus/platform/devices | grep -i -E "usb|phy|6a00000|6b00000|7060000|ehci|ohci"
echo "== drivers"; for d in dwc3-generic-plat sun60i-a733-u2phy sunxi-pck-600 ehci-platform ohci-platform; do printf '%s: ' $d; ls /sys/bus/platform/drivers/$d 2>/dev/null | grep -v -E "bind|uevent" | tr '\n' ' '; echo; done
echo "== deferred"; cat /sys/kernel/debug/devices_deferred 2>&1 | head
echo "== regulador vcc-pc-combo (cldo5)"; grep -i -E "vcc-pc-combo|cldo5" /sys/kernel/debug/regulator/regulator_summary 2>&1 | head -3
echo "== dispositivos USB"; for d in /sys/bus/usb/devices/*; do [ -f $d/idVendor ] && echo "$(basename $d) $(cat $d/idVendor):$(cat $d/idProduct) $(cat $d/product 2>/dev/null) speed=$(cat $d/speed)"; done
echo "RESULT usb_diag PASS"
