# Snapshot BSP vs r6

- BSP: `logs/20261208-032441-seguro-retrato/teste-retrato.txt`
- r6: `logs/20261208-032713-04667ef60d33/teste-retrato.txt`
- BSP: `Linux radxa-cubie-a7a 5.15.147-10-a733 #10 SMP PREEMPT Sat Sep 27 11:03:03 UTC 2025 aarch64 GNU/Linux`
- r6: `Linux a7a-trixie 7.4.0-rc6-a733bringup-r6+ #7 SMP PREEMPT Tue Dec  8 01:30:07 -03 2026 aarch64 GNU/Linux`

DT nodes: BSP 821, r6 191.

### Nodes (by address, children of / and /soc) only in BSP: 92

| address | node | compatible | status |
|---|---|---|---|
| 0 | `/soc@3000000/pd_vo_test@0` | "allwinner,sunxi-power-domain-test" | okay |
| 10 | `/soc@3000000/usbc0@10` | "allwinner,sunxi-otg-manager" | okay |
| 11 | `/soc@3000000/usbc1@11` |  | okay |
| 12 | `/soc@3000000/usbc2@12` | "allwinner,sunxi-plat-dwc3" | okay |
| 1000 | `/soc@3000000/rgb1@0001000` | "allwinner,rgb1" | disabled |
| 44000 | `/soc@3000000/dump_reg@44000` | "allwinner,sunxi-dump-reg" | okay |
| 54321 | `/soc@3000000/auto_print@54321` |  | okay |
| 1800000 | `/soc@3000000/gpu@1800000` | "img,gpu" | okay |
| 1c0e000 | `/soc@3000000/ve@1c0e000` | "allwinner,sunxi-cedar-ve" | okay |
| 1c10000 | `/soc@3000000/ve2@1c10000` | "allwinner,sunxi-cedar-ve2" | okay |
| 2020000 | `/soc@3000000/nsi-controller@2020000` | "allwinner,sunxi-nsi-v2" | okay |
| 2520000 | `/soc@3000000/ledc@2520000` | "allwinner,sunxi-leds" | disabled |
| 2521000 | `/soc@3000000/gpadc@2521000` | "allwinner,sunxi-gpadc-v101" | okay |
| 2524000 | `/soc@3000000/lradc@2524000` | "allwinner,keyboard_1350mv" | okay |
| 2525000 | `/soc@3000000/irtx@2525000` | "allwinner,irtx" | disabled |
| 2526000 | `/soc@3000000/irrx@2526000` | "allwinner,irrx" | disabled |
| 2527000 | `/soc@3000000/pwm@2527000` | "allwinner,sunxi-pwm-v203" | okay |
| 2527010 | `/soc@3000000/pwm0@2527010` | "allwinner,sunxi-pwm0" | disabled |
| 2527011 | `/soc@3000000/pwm0@2527011` | "allwinner,sunxi-pwm1" | disabled |
| 2527012 | `/soc@3000000/pwm0@2527012` | "allwinner,sunxi-pwm2" | disabled |
| 2527013 | `/soc@3000000/pwm0@2527013` | "allwinner,sunxi-pwm3" | disabled |
| 2527014 | `/soc@3000000/pwm0@2527014` | "allwinner,sunxi-pwm4" | okay |
| 2527015 | `/soc@3000000/pwm0@2527015` | "allwinner,sunxi-pwm5" | disabled |
| 2527016 | `/soc@3000000/pwm0@2527016` | "allwinner,sunxi-pwm6" | disabled |
| 2527017 | `/soc@3000000/pwm0@2527017` | "allwinner,sunxi-pwm7" | disabled |
| 2527018 | `/soc@3000000/pwm0@2527018` | "allwinner,sunxi-pwm8" | disabled |
| 2527019 | `/soc@3000000/pwm0@2527019` | "allwinner,sunxi-pwm9" | disabled |
| 2528000 | `/soc@3000000/pwm@2528000` | "allwinner,sunxi-pwm-v203" | okay |
| 2528010 | `/soc@3000000/pwm1@2528010` | "allwinner,sunxi-pwm10" | disabled |
| 2528011 | `/soc@3000000/pwm1@2528011` | "allwinner,sunxi-pwm11" | disabled |
| 2528012 | `/soc@3000000/pwm1@2528012` | "allwinner,sunxi-pwm12" | disabled |
| 2528013 | `/soc@3000000/pwm1@2528013` | "allwinner,sunxi-pwm13" | disabled |
| 2528014 | `/soc@3000000/pwm1@2528014` | "allwinner,sunxi-pwm14" | disabled |
| 2528015 | `/soc@3000000/pwm1@2528015` | "allwinner,sunxi-pwm15" | disabled |
| 2528016 | `/soc@3000000/pwm1@2528016` | "allwinner,sunxi-pwm16" | okay |
| 2528017 | `/soc@3000000/pwm1@2528017` | "allwinner,sunxi-pwm17" | disabled |
| 2528018 | `/soc@3000000/pwm1@2528018` | "allwinner,sunxi-pwm18" | okay |
| 2528019 | `/soc@3000000/pwm1@2528019` | "allwinner,sunxi-pwm19" | okay |
| 2531000 | `/soc@3000000/dmic_plat@2531000` | "allwinner,sunxi-snd-plat-dmic" | disabled |
| 2532000 | `/soc@3000000/i2s0_plat@2532000` | "allwinner,sunxi-snd-plat-i2s" | okay |
| 2533000 | `/soc@3000000/i2s1_plat@2533000` | "allwinner,sunxi-snd-plat-i2s" | disabled |
| 2534000 | `/soc@3000000/i2s2_plat@2534000` | "allwinner,sunxi-snd-plat-i2s" | disabled |
| 2535000 | `/soc@3000000/i2s3_plat@2535000` | "allwinner,sunxi-snd-plat-i2s" | okay |
| 2536000 | `/soc@3000000/i2s4_plat@2536000` | "allwinner,sunxi-snd-plat-i2s" | disabled |
| 2537000 | `/soc@3000000/owa_plat@2537000` | "allwinner,sunxi-snd-plat-owa" | disabled |
| 2540000 | `/soc@3000000/spi@2540000` | "allwinner,sunxi-spi-v1.3" | okay |
| 2541000 | `/soc@3000000/spi@2541000` | "allwinner,sunxi-spi-v1.4" | disabled |
| 2542000 | `/soc@3000000/spi@2542000` | "allwinner,sunxi-spi-v1.3" | disabled |
| 2543000 | `/soc@3000000/spi@2543000` | "allwinner,sunxi-spi-v1.3" | disabled |
| 2544000 | `/soc@3000000/spi@2544000` | "allwinner,sunxi-spi-v1.3" | disabled |
| 3000000 | `/soc@3000000/sram_ctrl@3000000` | "allwinner,sram_ctrl" | okay |
| 3004000 | `/soc@3000000/msgbox@3004000` | "allwinner,sun60iw2-msgbox" | disabled |
| 3005000 | `/soc@3000000/hwspinlock@3005000` | "allwinner,sunxi-hwspinlock" | disabled |
| 3009000 | `/soc@3000000/timer@3009000` | "allwinner,sun50i-timer" | okay |
| 3600000 | `/soc@3000000/npu@3600000` | "allwinner,npu" | okay |
| 4023000 | `/soc@3000000/sdmmc@4023000` | "allwinner,sunxi-mmc-v5p3x" | disabled |
| 4100000 | `/soc@3000000/udc-controller@4100000` | "allwinner,sunxi-udc" | okay |
| 4510000 | `/soc@3000000/ethernet@4510000` | "allwinner,sunxi-gmac-210", "snps,dwmac-5.20" | disabled |
| 4520000 | `/soc@3000000/ufs@04520000` | "allwinner,sunxi-ufs-v0" | okay |
| 4601000 | `/soc@3000000/dma-controller@4601000` | "allwinner,dma-v106" | okay |
| 4603000 | `/soc@3000000/ce@4603000` | "allwinner,sunxi-ce" | okay |
| 5000000 | `/soc@3000000/de@5000000` | "allwinner,display-engine-v352" | okay |
| 5400000 | `/soc@3000000/deinterlace@5400000` | "allwinner,sunxi-deinterlace" | okay |
| 5440000 | `/soc@3000000/g2d@5440000` | "allwinner,sunxi-g2d" | okay |
| 5500000 | `/soc@3000000/vo0@5500000` | "allwinner,tcon-top0" | okay |
| 5501000 | `/soc@3000000/tcon0@5501000` | "allwinner,tcon-lcd" | disabled |
| 5502000 | `/soc@3000000/tcon1@5502000` | "allwinner,tcon-lcd" | disabled |
| 5503000 | `/soc@3000000/tcon2@5503000` | "allwinner,tcon-lcd" | disabled |
| 5506000 | `/soc@3000000/dsi0@5506000` | "allwinner,dsi0" | disabled |
| 5507000 | `/soc@3000000/phy@5507000` | "allwinner,sunxi-dsi-combo-phy0,sun60iw2" | disabled |
| 5508000 | `/soc@3000000/dsi1@5508000` | "allwinner,dsi1" | disabled |
| 5509000 | `/soc@3000000/phy@5509000` | "allwinner,sunxi-dsi-combo-phy1,sun60iw2" | disabled |
| 5510000 | `/soc@3000000/vo1@5510000` | "allwinner,tcon-top1" | okay |
| 5520000 | `/soc@3000000/hdmi0@5520000` | "allwinner,sunxi-hdmi" | okay |
| 5720000 | `/soc@3000000/edp0@5720000` | "allwinner,drm-edp" | disabled |
| 5730000 | `/soc@3000000/tcon3@5730000` | "allwinner,tcon-tv" | okay |
| 5731000 | `/soc@3000000/tcon4@5731000` | "allwinner,tcon-tv" | okay |
| 5800800 | `/soc@3000000/vind@5800800` | "allwinner,sunxi-vin-media", "simple-bus" | disabled |
| 6000000 | `/soc@3000000/pcie@6000000` | "allwinner,sunxi-pcie-v300-rc" | okay |
| 7023000 | `/soc@3000000/pwm@7023000` | "allwinner,sunxi-pwm-v204" | okay |
| 7023010 | `/soc@3000000/s_pwm0@7023010` | "allwinner,sunxi-pwm20" | disabled |
| 7023011 | `/soc@3000000/s_pwm0@7023011` | "allwinner,sunxi-pwm21" | disabled |
| 7023012 | `/soc@3000000/s_pwm0@7023012` | "allwinner,sunxi-pwm22" | disabled |
| 7023013 | `/soc@3000000/s_pwm0@7023013` | "allwinner,sunxi-pwm23" | disabled |
| 7023014 | `/soc@3000000/s_pwm0@7023014` | "allwinner,sunxi-pwm24" | disabled |
| 7023015 | `/soc@3000000/s_pwm0@7023015` | "allwinner,sunxi-pwm25" | disabled |
| 7023016 | `/soc@3000000/s_pwm0@7023016` | "allwinner,sunxi-pwm26" | disabled |
| 7023017 | `/soc@3000000/s_pwm0@7023017` | "allwinner,sunxi-pwm27" | okay |
| 7023018 | `/soc@3000000/s_pwm0@7023018` | "allwinner,sunxi-pwm28" | disabled |
| 7023019 | `/soc@3000000/s_pwm0@7023019` | "allwinner,sunxi-pwm29" | disabled |
| 7040000 | `/soc@3000000/irrx@7040000` | "allwinner,irrx" | okay |
| 7092000 | `/soc@3000000/spi@7092000` | "allwinner,sunxi-spi-v1.3" | disabled |

### Nodes (by address, children of / and /soc) only in r6: 7

| address | node | compatible | status |
|---|---|---|---|
| 3400000 | `/soc@0/interrupt-controller@3400000` | "arm,gic-v3" | okay |
| 4100400 | `/soc@0/phy@4100400` | "allwinner,sun60i-a733-usb-phy" | okay |
| 6a00000 | `/soc@0/usb@6a00000` | "allwinner,sun60i-a733-dwc3" | okay |
| 6c80000 | `/soc@0/phy@6c80000` | "allwinner,sun60i-a733-combophy0" | disabled |
| 6ca0000 | `/soc@0/phy@6ca0000` | "allwinner,sun60i-a733-combophy1" | disabled |
| 7010320 | `/soc@0/interrupt-controller@7010320` | "allwinner,sun60i-a733-nmi", "allwinner,sun55i-a523-nmi" | okay |
| 7060000 | `/soc@0/power-controller@7060000` | "allwinner,sun60i-a733-pck-600" | okay |

### Nodes on both sides with a different status or compatible

| address | BSP | r6 |
|---|---|---|
| 2000000 | `pinctrl_test@2000000` okay "allwinner,sunxi-pinctrl-test" | `pinctrl@2000000` okay "allwinner,sun60i-a733-pinctrl" |
| 2002000 | `ccu@2002000` okay "allwinner,sun60iw2-ccu" | `clock-controller@2002000` okay "allwinner,sun60i-a733-ccu" |
| 2050000 | `watchdog@2050000` okay "allwinner,wdt-v103" | `watchdog@2050000` okay "allwinner,sun60i-a733-wdt", "allwinner,sun55i-a52 |
| 2500000 | `uart@2500000` okay "allwinner,uart-v100" | `serial@2500000` okay "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 2501000 | `uart@2501000` disabled "allwinner,uart-v100" | `serial@2501000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 2502000 | `uart@2502000` disabled "allwinner,uart-v100" | `serial@2502000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 2503000 | `uart@2503000` disabled "allwinner,uart-v100" | `serial@2503000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 2504000 | `uart@2504000` disabled "allwinner,uart-v100" | `serial@2504000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 2505000 | `uart@2505000` disabled "allwinner,uart-v100" | `serial@2505000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 2506000 | `uart@2506000` disabled "allwinner,uart-v100" | `serial@2506000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 2510000 | `twi@2510000` okay "allwinner,sunxi-twi-v101" | `i2c@2510000` okay "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2511000 | `twi@2511000` disabled "allwinner,sunxi-twi-v101" | `i2c@2511000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2512000 | `twi@2512000` disabled "allwinner,sunxi-twi-v101" | `i2c@2512000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2513000 | `twi@2513000` disabled "allwinner,sunxi-twi-v101" | `i2c@2513000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2514000 | `twi@2514000` disabled "allwinner,sunxi-twi-v101" | `i2c@2514000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2515000 | `twi@2515000` disabled "allwinner,sunxi-twi-v101" | `i2c@2515000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2516000 | `twi@2516000` disabled "allwinner,sunxi-twi-v101" | `i2c@2516000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2517000 | `twi@2517000` disabled "allwinner,sunxi-twi-v101" | `i2c@2517000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2518000 | `twi@2518000` disabled "allwinner,sunxi-twi-v101" | `i2c@2518000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2519000 | `twi@2519000` disabled "allwinner,sunxi-twi-v101" | `i2c@2519000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 251a000 | `twi@251A000` disabled "allwinner,sunxi-twi-v101" | `i2c@251a000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 251b000 | `twi@251B000` disabled "allwinner,sunxi-twi-v101" | `i2c@251b000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 251c000 | `twi@251C000` disabled "allwinner,sunxi-twi-v101" | `i2c@251c000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 2522000 | `ths@2522000` okay "allwinner,sun60iw2p1-ths" | `thermal-sensor@2522000` okay "allwinner,sun60i-a733-ths" |
| 3006000 | `sid@3006000` okay "allwinner,sunxi-sid" | `efuse@3006000` okay "allwinner,sun60i-a733-sid", "allwinner,sun50i-a64 |
| 4020000 | `sdmmc@4020000` okay "allwinner,sunxi-mmc-v5p3x" | `mmc@4020000` okay "allwinner,sun60i-a733-mmc", "allwinner,sun20i-d1- |
| 4021000 | `sdmmc@4021000` disabled "allwinner,sunxi-mmc-v5p3x" | `mmc@4021000` disabled "allwinner,sun60i-a733-mmc", "allwinner,sun20i-d1- |
| 4022000 | `sdmmc@4022000` okay "allwinner,sunxi-mmc-v4p6x" | `mmc@4022000` disabled "allwinner,sun60i-a733-mmc", "allwinner,sun20i-d1- |
| 4101000 | `ehci0-controller@4101000` okay "allwinner,sunxi-ehci0" | `usb@4101000` disabled "allwinner,sun60i-a733-ehci", "generic-ehci" |
| 4101400 | `ohci0-controller@4101400` okay "allwinner,sunxi-ohci0" | `usb@4101400` disabled "allwinner,sun60i-a733-ohci", "generic-ohci" |
| 4200000 | `ehci1-controller@4200000` okay "allwinner,sunxi-ehci1" | `usb@4200000` okay "allwinner,sun60i-a733-ehci", "generic-ehci" |
| 4200400 | `ohci1-controller@4200400` okay "allwinner,sunxi-ohci1" | `usb@4200400` okay "allwinner,sun60i-a733-ohci", "generic-ohci" |
| 4500000 | `ethernet@4500000` okay "allwinner,sunxi-gmac-210", "snps,dwmac-5.20" | `ethernet@4500000` okay "allwinner,sun60i-a733-gmac210", "snps,dwmac-5.20" |
| 6b00000 | `phy@6b00000` okay "allwinner,sunxi-plat-phy" | `phy@6b00000` okay "allwinner,sun60i-a733-u2phy" |
| 6c00000 | `serdes@6c00000` okay "allwinner,cadence-combophy" | `syscon@6c00000` disabled "allwinner,sun60i-a733-serdes-syscon", "syscon" |
| 7010000 | `r_ccu@7010000` okay "allwinner,sun60iw2-r-ccu" | `clock-controller@7010000` okay "allwinner,sun60i-a733-r-ccu" |
| 7025000 | `pinctrl@7025000` okay "allwinner,sun60iw2-r-pinctrl" | `pinctrl@7025000` okay "allwinner,sun60i-a733-r-pinctrl" |
| 7080000 | `uart@7080000` disabled "allwinner,uart-v100" | `serial@7080000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 7081000 | `uart@7081000` disabled "allwinner,uart-v100" | `serial@7081000` disabled "allwinner,sun60i-a733-uart", "snps,dw-apb-uart" |
| 7083000 | `twi@7083000` okay "allwinner,sunxi-twi-v101" | `i2c@7083000` okay "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 7084000 | `twi@7084000` okay "allwinner,sunxi-twi-v101" | `i2c@7084000` okay "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 7085000 | `twi@7085000` okay "allwinner,sunxi-twi-v101" | `i2c@7085000` disabled "allwinner,sun60i-a733-i2c", "allwinner,sun8i-v536 |
| 7090000 | `rtc_ccu@7090000` okay "allwinner,sun60iw2-rtc-ccu" | `rtc@7090000` okay "allwinner,sun60i-a733-rtc", "allwinner,sun50i-r32 |
| 8870000 | `cpupll_ccu@8870000` okay "allwinner,sun60iw2-cpupll" | `clock-controller@8870000` okay "allwinner,sun60i-a733-cpupll" |

## Regulators (sysfs)

| name | BSP µV / state | r6 µV / state |
|---|---|---|
| aldo1 | 3300000 enabled `axp8191-aldo1` | 3300000 enabled `vcc-pl-usb` |
| aldo2 | 2800000 disabled `axp8191-aldo2` | 2800000 disabled |
| aldo3 | 2800000 disabled `axp8191-aldo3` | 2800000 disabled |
| aldo4 | 2800000 disabled `axp8191-aldo4` | 2800000 disabled |
| aldo5 **≠** | 3300000 enabled `axp8191-aldo5` | 3300000 disabled `vcc-ac101-codec` |
| aldo6 | 1800000 disabled `axp8191-aldo6` | 1800000 disabled |
| bldo1 **≠** | 1800000 enabled `axp8191-bldo1` | 1800000 disabled `vcc-pe-pk-mcsi` |
| bldo2 | 1800000 disabled `axp8191-bldo2` | 1800000 disabled `vcc-lvds-lcd` |
| bldo3 | 1200000 disabled `axp8191-bldo3` | 1200000 disabled |
| bldo4 **≠** | 1800000 enabled `axp8191-bldo4` | 1800000 disabled `vcc18-codec` |
| bldo5 **≠** | 1800000 disabled `axp8191-bldo5` | 1800000 enabled |
| cldo1 | 1800000 enabled `axp8191-cldo1` | 1800000 enabled `vcc18-lpddr` |
| cldo2 **≠** | 1800000 enabled `axp8191-cldo2` | 1800000 disabled `vcc18-hdmi` |
| cldo3 | 1800000 enabled `axp8191-cldo3` | 1800000 enabled `vcc-pll-dram-avcc` |
| cldo4 | 1800000 disabled `axp8191-cldo4` | 1800000 disabled |
| cldo5 | 1800000 enabled `axp8191-cldo5` | 1800000 enabled `vcc-pc-combo` |
| dc1sw1 |  enabled `axp8191-dc1sw1` | — |
| dc1sw2 |  enabled `axp8191-dc1sw2` | — |
| dcdc1 | 3300000 enabled `axp8191-dcdc1` | 3300000 enabled `vcc-wifi-hub-pci-gpio-led` |
| dcdc2 | 800000 enabled `axp8191-dcdc2` | 800000 enabled `vdd-sys-dram-ve-combo` |
| dcdc3 | 800000 enabled `axp8191-dcdc3` | 800000 enabled `vdd-cpub` |
| dcdc4 **≠** | 800000 enabled `axp8191-dcdc4` | 800000 disabled `vdd-gpu` |
| dcdc5 **≠** | 840000 enabled `axp8191-dcdc5` | 800000 enabled `vdd-cpul` |
| dcdc6 | 560000 enabled `axp8191-dcdc6` | 560000 enabled `vcc-draml-vddq` |
| dcdc7 | 1080000 enabled `axp8191-dcdc7` | 1080000 enabled `vcc-dram` |
| dcdc8 **≠** | 1200000 enabled `axp8191-dcdc8` | 1200000 disabled `vcc-ufs-io` |
| dcdc9 | 1240000 enabled `axp8191-dcdc9` | 1240000 enabled `eldo-input` |
| dldo1 | 1800000 enabled `axp8191-dldo1` | 1800000 enabled `vcc-efuse` |
| dldo2 | 3300000 disabled `axp8191-dldo2` | 3300000 disabled |
| dldo3 | 2800000 disabled `axp8191-dldo3` | 2800000 disabled |
| dldo4 | 3300000 disabled `axp8191-dldo4` | 3300000 disabled |
| dldo5 | 2800000 disabled `axp8191-dldo5` | 2800000 disabled |
| dldo6 **≠** | 2500000 enabled `axp8191-dldo6` | 2500000 disabled `vcc-ufs` |
| eeprom_wp | 3300000 enabled | — |
| eldo1 **≠** | 1075000 enabled `axp8191-eldo1` | 900000 enabled `vcc09-lpddr5` |
| eldo2 | 800000 enabled `axp8191-eldo2` | 800000 enabled |
| eldo3 | 1200000 disabled `axp8191-eldo3` | 1200000 disabled |
| eldo4 | 1200000 disabled `axp8191-eldo4` | 1200000 disabled |
| eldo5 | 1200000 disabled `axp8191-eldo5` | 1200000 disabled |
| eldo6 | 800000 enabled `axp8191-eldo6` | 800000 enabled `vdd-cpus-usb` |
| ldo-input | — | 2400000  |
| regulator-dummy |   |   |
| rtc-ldo | — | 1800000  `vcc-rtc` |
| rtcldo | 1800000  `axp8191-rtcldo` | — |
| swout1 | — |  enabled `vcc-pd-pj-lcd-ephy` |
| swout2 | — |  enabled `vcc-io-sd-emmc-ph-usb` |
| usb0-vbus | 5000000 enabled | — |
| usb1-vbus | 5000000 enabled | — |
| vcc-5v | — | 5000000  |
| vcc5v0-usb20 | — | 5000000 enabled |
| vcc5v0-usb30-otg | — | 5000000 enabled |
| vdd_sys | 900000  | — |
| wifi-chip-en | — | 3300000 enabled |
| wifi-power-en | — | 3300000 enabled |
| wifi_chip_en | 3300000 enabled | — |
| wifi_power_en | 3300000 enabled | — |

## Clocks with the same name and a different rate or enable state

(only in BSP: 280, only in r6: 218, in both: 107)

| clock | BSP Hz (en) | r6 Hz (en) |
|---|---|---|
| ahb | 200000000 (0) | 200000000 (9) |
| apb0 | 100000000 (0) | 100000000 (1) |
| de0 | 600000000 (0) | 696000000 (0) |
| dram0 | 450000000 (0) | 450000000 (1) |
| gic | 480000000 (0) | 480000000 (1) |
| gmac0-phy | 25000000 (1) | 150000000 (0) |
| gpu0 | 600000000 (0) | 840000000 (0) |
| hdcp-esm | 300000000 (1) | 300000000 (0) |
| hdmi-sfr | 24000000 (1) | 24000000 (0) |
| iosc | 16000000 (0) | 14254180 (1) |
| npu | 1008000000 (1) | 840000000 (0) |
| osc32k | 32768 (0) | 32768 (1) |
| pll-de | 1800000000 (0) | 2088000000 (0) |
| pll-de-3x | 600000000 (0) | 696000000 (0) |
| pll-de-4x | 900000000 (0) | 1044000000 (0) |
| pll-npu | 1008000000 (1) | 840000000 (0) |
| r-pwm | 26000000 (1) | 26000000 (0) |
| res-dcap-24m | 26000000 (4) | 26000000 (0) |
| spi0 | 8000000 (1) | 24000000 (0) |
| timer0 | 6000000 (1) | 6000000 (0) |
| timer1 | 24000000 (1) | 24000000 (0) |
| ve-enc0 | 696000000 (0) | 546000000 (0) |

## Pins used differently (empty = free)

| pin | BSP | r6 |
|---|---|---|
| PB2 | GPIO 2000000.pinctrl:34 |  |
| PB4 | device 2532000.i2s0_plat function io_disabled group PB4 |  |
| PB5 | device 2532000.i2s0_plat function io_disabled group PB5 |  |
| PB6 | device 2532000.i2s0_plat function io_disabled group PB6 |  |
| PB7 | device 2532000.i2s0_plat function io_disabled group PB7 |  |
| PB8 | device 2532000.i2s0_plat function io_disabled group PB8 |  |
| PB9 |  | device 2500000.serial function uart0 group PB9 |
| PB10 |  | device 2500000.serial function uart0 group PB10 |
| PC0 | device 4022000.sdmmc function gpio_in group PC0 |  |
| PC1 | device 4022000.sdmmc function gpio_in group PC1 |  |
| PC2 | device 2540000.spi function spi0 group PC2 |  |
| PC3 | device 2540000.spi function spi0 group PC3 |  |
| PC4 | device 2540000.spi function spi0 group PC4 |  |
| PC5 | device 4022000.sdmmc function gpio_in group PC5 |  |
| PC6 | device 4022000.sdmmc function gpio_in group PC6 |  |
| PC8 | device 4022000.sdmmc function gpio_in group PC8 |  |
| PC9 | device 4022000.sdmmc function gpio_in group PC9 |  |
| PC10 | device 4022000.sdmmc function gpio_in group PC10 |  |
| PC11 | device 4022000.sdmmc function gpio_in group PC11 |  |
| PC12 | device 2540000.spi function spi0 group PC12 |  |
| PC13 | device 4022000.sdmmc function gpio_in group PC13 |  |
| PC14 | device 4022000.sdmmc function gpio_in group PC14 |  |
| PC15 | device 4022000.sdmmc function gpio_in group PC15 |  |
| PC16 | device 4022000.sdmmc function gpio_in group PC16 |  |
| PE12 | GPIO 2000000.pinctrl:140 |  |
| PE13 | GPIO 2000000.pinctrl:141 |  |
| PF0 | device 4020000.sdmmc function sdc0 group PF0 | device 4020000.mmc function mmc0 group PF0 |
| PF1 | device 4020000.sdmmc function sdc0 group PF1 | device 4020000.mmc function mmc0 group PF1 |
| PF2 | device 4020000.sdmmc function sdc0 group PF2 | device 4020000.mmc function mmc0 group PF2 |
| PF3 | device 4020000.sdmmc function sdc0 group PF3 | device 4020000.mmc function mmc0 group PF3 |
| PF4 | device 4020000.sdmmc function sdc0 group PF4 | device 4020000.mmc function mmc0 group PF4 |
| PF5 | device 4020000.sdmmc function sdc0 group PF5 | device 4020000.mmc function mmc0 group PF5 |
| PG8 | device 2510000.twi function twi0 group PG8 | device 2510000.i2c function i2c0 group PG8 |
| PG9 | device 2510000.twi function twi0 group PG9 | device 2510000.i2c function i2c0 group PG9 |
| PH0 | device 4500000.ethernet function rgmii0 group PH0 | device 4500000.ethernet function gmac0 group PH0 |
| PH1 | device 4500000.ethernet function rgmii0 group PH1 | device 4500000.ethernet function gmac0 group PH1 |
| PH2 | device 4500000.ethernet function rgmii0 group PH2 | device 4500000.ethernet function gmac0 group PH2 |
| PH3 | device 4500000.ethernet function rgmii0 group PH3 | device 4500000.ethernet function gmac0 group PH3 |
| PH4 | device 4500000.ethernet function rgmii0 group PH4 | device 4500000.ethernet function gmac0 group PH4 |
| PH5 | device 4500000.ethernet function rgmii0 group PH5 | device 4500000.ethernet function gmac0 group PH5 |
| PH6 | device 4500000.ethernet function rgmii0 group PH6 | device 4500000.ethernet function gmac0 group PH6 |
| PH7 | device 4500000.ethernet function rgmii0 group PH7 | device 4500000.ethernet function gmac0 group PH7 |
| PH8 | device 4500000.ethernet function rgmii0 group PH8 | device 4500000.ethernet function gmac0 group PH8 |
| PH9 | device 4500000.ethernet function rgmii0 group PH9 | device 4500000.ethernet function gmac0 group PH9 |
| PH10 | device 4500000.ethernet function rgmii0 group PH10 | device 4500000.ethernet function gmac0 group PH10 |
| PH11 | device 4500000.ethernet function rgmii0 group PH11 | device 4500000.ethernet function gmac0 group PH11 |
| PH12 | device 4500000.ethernet function rgmii0 group PH12 | device 4500000.ethernet function gmac0 group PH12 |
| PH13 | device 4500000.ethernet function rgmii0 group PH13 | device 4500000.ethernet function gmac0 group PH13 |
| PH14 | device 4500000.ethernet function rgmii0 group PH14 | device 4500000.ethernet function gmac0 group PH14 |
| PH15 | device 4500000.ethernet function rgmii0 group PH15 | device 4500000.ethernet function gmac0 group PH15 |
| PL0 | device 7083000.twi function s_twi0 group PL0 | device 7083000.i2c function r_i2c0 group PL0 |
| PL1 | device 7083000.twi function s_twi0 group PL1 | device 7083000.i2c function r_i2c0 group PL1 |
| PL4 | device 7085000.twi function s_twi2 group PL4 |  |
| PL5 | device 7085000.twi function s_twi2 group PL5 |  |
| PL11 | GPIO 7025000.pinctrl:363 |  |
| PL12 | device 7084000.twi function s_twi1 group PL12 | device 7084000.i2c function r_i2c1 group PL12 |
| PL13 | device 7084000.twi function s_twi1 group PL13 | device 7084000.i2c function r_i2c1 group PL13 |

## BSP: platform devices without a driver

`0.pinctrl_test`, `2524000.lradc`, `2527014.pwm0`, `2528016.pwm1`, `2528018.pwm1`, `2528019.pwm1`, `3000000.sram_ctrl`, `3006000.sid`, `3009000.timer`, `4603000.ce`, `5440000.g2d`, `7023017.s_pwm0`, `7040000.irrx`, `7060000.pck-600`, `8860000.dsufreq`, `axp8191-temp-ctrl.0`, `cluster0-opp-table`, `cluster1-opp-table`, `dram`, `dsu-opp-table`, `firmware:android`, `firmware:optee`, `npu-opp-table`, `platform-framebuffer.0`, `soc@3000000:btlpm`, `soc@3000000:gpu-opp-table`, `soc@3000000:pd_gpu_core_test@0`, `soc@3000000:pd_gpu_top_test@0`, `timer_arch`, `ve-opp-table`

Deferred probes: none

USB:
```
Bus 004 Device 001: ID 1d6b:0001 Linux Foundation 1.1 root hub
Bus 003 Device 002: ID 13fe:1d00 Kingston Technology Company Inc. DataTraveler 2.0 1GB/4GB Flash Drive / Patriot Xporter 4GB Flash Drive
Bus 003 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 002 Device 001: ID 1d6b:0003 Linux Foundation 3.0 root hub
Bus 001 Device 006: ID a69c:8d80 aicsemi AIC Wlan
Bus 001 Device 005: ID 05dc:a81d Lexar Media, Inc. LJDTT16G [JumpDrive 16GB]
Bus 001 Device 004: ID 154b:00ed PNY USB 3.0 FD
Bus 001 Device 003: ID 154b:00ed PNY USB 3.0 FD
Bus 001 Device 002: ID 1a40:0101 Terminus Technology Inc. Hub
Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
/:  Bus 04.Port 1: Dev 1, Class=root_hub, Driver=sunxi-ohci/1p, 12M
/:  Bus 03.Port 1: Dev 1, Class=root_hub, Driver=sunxi-ehci/1p, 480M
    |__ Port 1: Dev 2, If 0, Class=Mass Storage, Driver=usb-storage, 480M
/:  Bus 02.Port 1: Dev 1, Class=root_hub, Driver=xhci-hcd/1p, 10000M
/:  Bus 01.Port 1: Dev 1, Class=root_hub, Driver=xhci-hcd/1p, 480M
    |__ Port 1: Dev 2, If 0, Class=Hub, Driver=hub/4p, 480M
        |__ Port 1: Dev 3, If 0, Class=Mass Storage, Driver=usb-storage, 480M
        |__ Port 2: Dev 4, If 0, Class=Mass Storage, Driver=usb-storage, 480M
        |__ Port 3: Dev 5, If 0, Class=Mass Storage, Driver=usb-storage, 480M
        |__ Port 4: Dev 6, If 0, Class=Vendor Specific Class, Driver=, 480M
```

## r6: platform devices without a driver

`psci`, `psci-cpuidle`, `timer`

Deferred probes: none

USB:
```
Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 001 Device 002: ID 1a40:0101 Terminus Technology Inc. Hub
Bus 001 Device 003: ID 154b:00ed PNY USB 3.0 FD
Bus 001 Device 004: ID 154b:00ed PNY USB 3.0 FD
Bus 001 Device 005: ID 05dc:a81d Lexar Media, Inc. LJDTT16G [JumpDrive 16GB]
Bus 001 Device 007: ID a69c:8d81 AICSemi AIC 8800D80
Bus 002 Device 001: ID 1d6b:0003 Linux Foundation 3.0 root hub
Bus 003 Device 001: ID 1d6b:0001 Linux Foundation 1.1 root hub
Bus 004 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
Bus 004 Device 002: ID 13fe:1d00 Phison Electronics Corp. DataTraveler 2.0 1GB/4GB Flash Drive / Patriot Xporter 4GB Flash Drive
/:  Bus 001.Port 001: Dev 001, Class=root_hub, Driver=xhci-hcd/1p, 480M
    |__ Port 001: Dev 002, If 0, Class=Hub, Driver=hub/4p, 480M
        |__ Port 001: Dev 003, If 0, Class=Mass Storage, Driver=usb-storage, 480M
        |__ Port 002: Dev 004, If 0, Class=Mass Storage, Driver=usb-storage, 480M
        |__ Port 003: Dev 005, If 0, Class=Mass Storage, Driver=usb-storage, 480M
        |__ Port 004: Dev 007, If 0, Class=Wireless, Driver=btusb, 480M
        |__ Port 004: Dev 007, If 1, Class=Wireless, Driver=btusb, 480M
        |__ Port 004: Dev 007, If 2, Class=Vendor Specific Class, Driver=aic8800_fdrv, 480M
/:  Bus 002.Port 001: Dev 001, Class=root_hub, Driver=xhci-hcd/1p, 10000M
/:  Bus 003.Port 001: Dev 001, Class=root_hub, Driver=ohci-platform/1p, 12M
/:  Bus 004.Port 001: Dev 001, Class=root_hub, Driver=ehci-platform/1p, 480M
    |__ Port 001: Dev 002, If 0, Class=Mass Storage, Driver=usb-storage, 480M
```
