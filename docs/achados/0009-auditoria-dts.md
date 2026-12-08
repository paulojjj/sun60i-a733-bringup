# Finding 0009 — DTS audit: BSP × mainline snapshot (plan 0001, Phase 0)

Issue #22. Date: 2026-11-30. Board Cubie A7A V1.10, 8 GB, TTL adapter disconnected.

## How it was measured

- `lab/testes/retrato.sh` (read-only) runs on the board and dumps: the loaded FDT
  (`/sys/firmware/fdt`), `regulator_summary` + sysfs, `clk_summary`, genpd, GPIOs, pinmux/pinconf,
  interrupts, `iomem`, platform drivers, `devices_deferred`, `lsusb`, modules and dmesg warnings.
- `lab/retrato-compara.py` matches nodes by address (names differ between BSP and mainline),
  regulators by PMIC rail and pins by name, and generates `dados-0009/compara.md`.
- Collections (no serial, `lab/run-sem-serial.sh`, repository commit `fd445f4`):
  - BSP: `ENTRY_HOST=10.1.50.113 ENTRY_LABEL=seguro lab/run-sem-serial.sh retrato 300` —
    5.15.147-10-a733, `logs/20261130-161723-semserial-retrato` → `dados-0009/retrato-bsp.txt.gz`.
  - mainline: `ENTRY_LABEL=teste lab/run-sem-serial.sh retrato 300` — 7.4.0-rc1-a733bringup-kasan+
    #11 (Wi-Fi lab kernel: base B + USB/combophy LAB, worktree `../wt/wifi-k`
    @ 8f7ee9cf8) → `dados-0009/retrato-mainline.txt.gz`.
  - Both: `RESULT retrato PASS`, 21 sections, 0 oopses.
- `BSP.dts` and `mainline.dts` are the tree actually loaded (after the U-Boot fixups).

## Results

### 1. Voltages: all equal to the BSP

The 37 adjustable AXP318W rails (aldo1–6, bldo1–5, cldo1–5, dcdc1–9, dldo1–6, eldo1–6) have **the
same voltage** on both sides (including eldo1 = 1.075 V, dcdc6 = 0.56 V, dcdc7 = 1.08 V,
dcdc9 = 1.24 V). The only differences are on/off:

| rail | BSP | mainline | reading |
|---|---|---|---|
| aldo5 `vcc-ac101-codec` | on | off | audio codec without a mainline driver; no effect today |
| bldo4 `vcc18-codec` | on | off | same |
| dc1sw1, dc1sw2 | on | `swout1`, `swout2` | **same thing, different name**: they are the SWOUT1/SWOUT2 outputs of the AXP318W (schematic p. 4); on on both sides |
| `usb0-vbus` (PL2), `usb1-vbus` (PM5) | fixed, on | do not exist | VBUS switches of the USB-A ports; see Phase 1 |
| `eeprom_wp` (PC7) | fixed, on | — (becomes `wp-gpios`) | see item 3 |
| `vdd_sys` 0.9 V | fixed | does not exist | dummy BSP regulator (no GPIO) — to be confirmed |

### 2. Nodes that only the BSP enables (what is missing in mainline)

Among the 96 BSP-only nodes, the ones that matter for "headless Debian" (full list in
`dados-0009/compara.md`):

| block | BSP | mainline | priority |
|---|---|---|---|
| EHCI/OHCI 0 and 1 (`4101000`, `4200000`) | okay | nodes exist, **disabled** | high: USB 2.0 ports |
| eMMC/SDC2 `4022000` (pins PC0–PC16) | okay | disabled | medium: does the V1.10 board have eMMC? check |
| SPI0 `2540000` (PC2–PC4, PC12) + W25Q64JW flash | okay | no node | medium (do not write: gate) |
| PCIe `6000000` + PERST/WAKE (PE13 `reset`, PE12 `wake`) | okay | node outside soc, no GPIO | M3 |
| R-TWI2 `7085000` (PL4/PL5) | okay | disabled | low: find out what is on the bus |
| watchdog `2050000`, THS (thermal sensor) `2522000`, GPADC, LRADC | okay | no node | medium: watchdog and temperature |
| PWM, IR, audio (I2S0/I2S3, headphone detect PB2/PL11), GPU, VE, NPU, video | okay | no node | out of scope |

### 3. EEPROM write-protect polarity — mainline is right, the BSP does not protect

- BSP: PC7 as fixed regulator `eeprom_wp`, active high, **on** → pin at 1.
- mainline: `eeprom@50 { wp-gpios = <&pio 2 7 GPIO_ACTIVE_LOW>; }` → pin at 0 (`gpio-71 wp out lo`).
- Schematic V1.10, p. 19 (`dados-0009/esquema-p19-eeprom-wp.png`): the BL24C16F's WP has a 10 kΩ
  pull-up (R207) to ALDO1, and the N-MOSFET Q10 (WNM6002) with its gate on `PC7_EEP_WP` pulls it to
  ground. So **PC7 = 1 → WP = 0 → writable**; PC7 = 0 → WP = 1 → protected.
- Conclusion: mainline's `GPIO_ACTIVE_LOW` matches the hardware; the BSP leaves the EEPROM always
  writable. Nothing to fix in mainline.

### 4. Clocks

107 clocks with the same name on both sides; 22 with a different rate or enable state. The ones
that matter:

| clock | BSP | mainline | reading |
|---|---|---|---|
| `gmac0-phy` | 25 MHz, on | 150 MHz, off | already tested in finding 0007: the PHY has its own crystal; no effect |
| `iosc` | 16 MHz | 14.39 MHz measured | internal RC oscillator; mainline measures it, the BSP uses the nominal value |
| `npu`, `gpu0`, `pll-de`, `ve-enc0` | BSP rates | others | no driver in mainline; no effect |

### 5. Pins

Apart from the blocks in item 2, the pins in use match (SD on PF0–PF5, Ethernet on PH0–PH15, I2C
PG8/PG9, PL0/PL1, PL12/PL13, PHY reset PH16, LEDs PJ26/PJ27, Wi-Fi PM0/PM1). UART0 (PB9/PB10)
only shows up in mainline because the BSP does not reserve it through pinctrl.

### 6. USB

Both sides enumerate the `1a40:0101` hub and the `a69c:8d80` Wi-Fi on the xHCI. The BSP also has the
EHCI/OHCI buses (empty at collection time), which are disabled in mainline.


## Phase 1 — check against the V1.10 schematic (2026-11-30)

### USB: what powers each port (p. 14, `dados-0009/esquema-p14-usb.png`)

| signal | pin | switch | output | powers |
|---|---|---|---|---|
| `USB0-DRVVBUS` | PL2 | U2 SGM2576 (EN with 100 kΩ pull-down, R56) | `VCC5V0_USB30_OTG` | VBUS of the bottom USB-A port (USB 3) |
| `USB_HOST_EN` | PM5 | U5 SGM2576 (EN with 100 kΩ pull-down, R65) | `VCC5V0_USB20` | VBUS of the top USB-A port and of connector J4 (two USB 2.0) |

- The FE1.1s hub (U6) is powered by `VCC_3V3_USB20HUB` ← DCDC1, with no switch: that is why the
  Wi-Fi (hub port 4) works even without VBUS on the ports.
- Data pairs: the hub upstream goes to the SoC's `USB2` pair (the one the xHCI/DWC3 uses in
  mainline: hub on `xhci-hcd` bus 1). The bottom USB-A port has its USB 2.0 pair on `USB1-DM/DP`
  (EHCI1/OHCI1 @ `4200000`, disabled in mainline) and the SuperSpeed `USB_SS*` lines on the combophy
  (DWC3). `USB0` goes to the USB-C (p. 15, OTG = EHCI0/OHCI0/UDC @ `4100000`).
- R-PIO reading on the BSP (`lab/testes/pio-regs.sh`, read-only, NCAT2 layout of the mainline
  driver; controls PM0/PM1 = output at 1 and PL0 = function 2 match):
  `PL2 mux=1 dado=1`, `PM5 mux=1 dado=1` → **the BSP turns on both VBUS switches**
  (`logs/20261130-173210-semserial-pio-regs`).
- Reading on mainline (same test, `ENTRY_LABEL=teste lab/run-sem-serial.sh pio-regs 120`,
  `logs/20261130-175512-semserial-pio-regs`; controls PM0/PM1/PL0 same as the BSP):
  `PL2 mux=1 dado=1` (U-Boot leaves it on; the kernel does not claim the pin) and
  **`PM5 mux=15` (pin disabled, high impedance)** → with the 100 kΩ pull-down on U5's EN,
  **the top USB-A port and J4 have no 5 V on mainline**. The bottom port has 5 V (inherited from
  U-Boot), but its USB 2.0 pair does not work because EHCI1/OHCI1 are disabled;
  only USB 3 devices would enumerate on it, through the DWC3.

### PCIe (p. 16, `dados-0009/esquema-p16-pcie.png`)

- FPC connector J3 (2×8): 5 V straight from `VCC5V0_SYS` (no switch), `POWER-EN` ← `PCIE_PWR_EN` (PE11),
  `WAKE` ← PE12, `CLKREQ` ← `PCIE-CLKREQn`, `RESET` ← PE13. WAKE, CLKREQ and PERST go through
  MOSFET level shifters (Q4–Q6, non-inverting) between VCC-PE and 3.3 V.
- The BSP claims PE12 (`wake`) and PE13 (`reset`), but not PE11. Mainline's `pcie@6000000` node has
  no `reset-gpios` and no regulator/`POWER-EN`. Left for M3.

### Other items

- **dc1sw1/dc1sw2** = SWOUT1 (`VCC33-LCD`, "3.3V with ON/OFF") and SWOUT2 (`VCC-CARD`, `VCC-3V3`,
  `VCC-eMMC`) of the AXP318W (p. 4). They already exist in mainline as `swout1`/`swout2`. Resolved.
- **R-TWI2** (PL4/PL5, `S_TWI2_*`): goes to the AC101 audio codec (p. 12). Out of scope.
- **eMMC/SPI**: p. 9 has an eMMC/UFS module socket (`EMMC_UFS_NOR`, `eMMC_PLUG`/`UFS_PLUG`) and the
  W25Q64 SPI flash (SPI0). In the BSP snapshot the SDC2 pins are in `gpio_in` (idle state),
  consistent with an empty socket — **confirm with the human** whether there is an eMMC/UFS module.
  Touching the SPI flash is a human gate; do not do it.

### Candidate patch (human gate: regulator in DT)

Two 5 V `regulator-fixed` nodes (`vcc5v0-usb30-otg` on PL2, `vcc5v0-usb20` on PM5, active high,
`vin-supply` = system 5 V), used as `vbus-supply`/`phy-supply` of `usbphy` and with EHCI1/OHCI1
enabled. Needs human authorization before testing (rule 2 of CLAUDE.md).

### VBUS fragment test (gate approved by the human on 2026-11-30)

DTB = DTB installed in `/boot/teste` + `patches-lab/usb-vbus/cubie-a7a-usb-vbus.dts-frag` (normalized
diff: only the 2 regulators, `usb1_vbus-supply` and `okay` on usbphy/EHCI1/OHCI1), entry
`teste-usbvbus` (`/boot/teste/usbvbus.dtb`, md5 e1f5e868…). Same kernel #11. USB 2.0 flash drive
(Lexar 16 GB) on the top USB-A and USB 3 SSD (A-DATA SD600Q) on the bottom one. Board without
eMMC/UFS (confirmed by the human). Test `lab/testes/usb-vbus.sh` (128 MiB read with `dd`,
read-only).

| | control (`ENTRY_LABEL=teste`) | fragment (`ENTRY_LABEL=teste-usbvbus`) |
|---|---|---|
| PL2 / PM5 | 1 / off (mux 15) | 1 / 1 |
| regulators | — | `vcc5v0-usb30-otg` and `vcc5v0-usb20` enabled |
| USB 2.0 flash drive (top) | does not appear | hub port 1, 480M, `usb-storage`, **28.7 MB/s** |
| USB 3 SSD (bottom) | does not appear | DWC3 SuperSpeed 5000M, `uas`, **163 MB/s** |
| EHCI1/OHCI1 | — | come up (`ehci-platform`, `ohci-platform`), no device |
| result | `RESULT usb_vbus FAIL (0 discos)` | `RESULT usb_vbus PASS` |

Logs: `logs/20261130-182139-semserial-usb-vbus` and `logs/20261130-182347-semserial-usb-vbus`
(`dados-0009/usb-vbus-controle.txt.gz`, `usb-vbus-usbvbus.txt.gz`). The board went back to safe in
both.

Open items:
- In the control run the SSD on the bottom port did not appear either, even though PL2 was already
  at 1. Cause not investigated (maybe the VBUS inherited from U-Boot only comes up after the DWC3
  scan, or something in the usbphy); the fragment fixes it.
- ~~The USB 2.0 pair of the bottom port (EHCI1) was not exercised~~ → **tested** (round 2, below).

Round 2 (the human swapped the devices between ports): USB 2.0 flash drive on the **bottom** port
and SSD on one of the **J4** ports.
- mainline + fragment (`logs/20261130-183207-semserial-usb-vbus`): flash drive on **EHCI1**
  (`ehci-platform`, 480M), **27.5 MB/s** → EHCI1 + bottom-port VBUS work. The SSD on J4 **does not
  appear**: no hub message on ports 2/3, with `vcc5v0-usb20` on and PM5 = 1.
- Control on the BSP, same arrangement (`logs/20261130-183526-semserial-usb-vbus`): same — flash
  drive on `sunxi-ehci` (26.4 MB/s), SSD on J4 absent. **It is not the mainline DT.** Still need to
  separate the device from the port (swap port or device).
- Incident: when returning the BSP test to safe, the board did not boot. The TTL adapter had been
  reconnected (`/dev/ttyUSB0`, 17:52) and `run-sem-serial.sh` reboots without TX in break
  (issue #10). Recovered with `console.py boot --entry 1`. `run-sem-serial.sh` now refuses to run
  with the adapter present (commit f59afbb on `t/21-wifi-bsp`); use `run-sem-tx.sh`
  (`teste-usbvbus` = entry 10).

Round 3 (`ENTRY=10 lab/run-sem-tx.sh usb-vbus 300`, `logs/20261130-184821-semtx-usb-vbus`):
flash drive on the **same J4 port** where the SSD failed and SSD back on the bottom port.
- Flash drive on J4 → hub port 2, 480M, **28.8 MB/s** → **this J4 port works**; the round 2 failure
  was the SSD's.
- The SSD on the bottom port **did not appear either** (in round 1, with the same DTB, it appeared
  at SuperSpeed): no message, not even an attempt at USB 2.0 through EHCI1. Together with the
  failure on J4 on both kernels, this points to the **SSD/cable** (power or seating), not to the DT.

Round 4 (`logs/20261130-185206-semtx-usb-vbus`): flash drive on the **other J4 port** and SSD
reseated by the human on the bottom port → `RESULT usb_vbus PASS`. Flash drive on hub port 3
(480M, **29.8 MB/s**), SSD at SuperSpeed (`uas`, 5000M, **159 MB/s**). Confirms that the SSD's
absence was a bad contact.

**Summary of the 4 USB-A ports with the VBUS fragment (mainline):**

| port | bus | result |
|---|---|---|
| top USB-A | hub port 1 (DWC3, VBUS PM5) | ok, 28.7 MB/s (USB 2.0) |
| bottom USB-A, USB 2.0 | EHCI1 (VBUS PL2) | ok, 27.5 MB/s |
| bottom USB-A, USB 3 | DWC3 SuperSpeed (VBUS PL2) | ok, 159–163 MB/s |
| J4 (two ports) | hub ports 2 and 3 (VBUS PM5) | ok, 28.8 and 29.8 MB/s |

Without the fragment, the top USB-A and J4 have no 5 V and the USB 2.0 part of the bottom port
does not work (EHCI1 disabled).

Round 5 (`logs/20261130-190644-semtx-usb-vbus`): SSD reseated on **J4 port 2** (the same as in
round 2) and a second USB 3 device (PNY flash drive `154b:00ed`) on the bottom port.
- PNY flash drive: SuperSpeed 5000M, **88.3 MB/s** → the bottom port's USB 3 works with another
  device.
- SSD on J4 port 2: **does not appear again**, with no hub message at all. This port works with the
  USB 2.0 flash drive (round 3), and the SSD failed on it on the BSP as well (round 2). So the
  problem is **the SSD on a USB 2.0 port behind the hub**, not the DT nor a bad contact. Untested
  hypotheses: the SSD's inrush current is above what this switch/hub tolerates, or the SSD's USB
  bridge does not work in USB 2.0. Separating these requires measuring the current or testing the
  SSD on another USB 2.0 port (outside the DT scope).

### Watchdog (2026-11-30)

- Mainline: the `sunxi_wdt` driver already has `allwinner,sun55i-a523-wdt`. The A733 BSP
  (radxa/allwinner-bsp @ cubie-aiot-v1.4.6, `sun60iw2p1.dtsi`) uses `allwinner,wdt-v103` at
  `0x2050000`, IRQ **SPI 106**. In the BSP's `sunxi_wdt.c`, `wdt_v103_reg` (ctrl 0x0c, cfg 0x10,
  mode 0x14, shift 4, mask 0x03, value 0x01, key 0x16AA0000) is identical to mainline's
  `sun55i_wdt_reg`, and the A523 BSP uses the same `wdt-v103`. So the A733 uses the A523 driver
  unchanged.
- Test (`lab/testes/watchdog.sh`, entry `teste-wdt` = VBUS DTB + watchdog node,
  `ENTRY=11 lab/run-sem-tx.sh watchdog 120`):
  - probe: `sunxi-wdt 2050000.watchdog: Watchdog enabled (timeout=16 sec)`; **systemd takes over the
    watchdog by itself** (lab config `RuntimeWatchdogSec=15`, M0) and the board stays up → feeding
    works;
  - to measure the reset, the test sets `RuntimeWatchdogSec=0` in `/run/systemd/system.conf.d/`
    (tmpfs; systemd 247 does not accept `off`), arms it with 10 s, feeds it for 20 s (no reset) and
    stops: the last serial mark before BOOT0 was **9.0 s** in both runs
    (`logs/20261130-191844-semtx-watchdog`, `logs/20261130-192645-semtx-watchdog`, the 2nd with the
    interrupt fixed to 4 cells) → reset between ~9 and ~10.5 s after the last keepalive,
    consistent with 10 s. The resolution (~1 s) cannot separate an error of ~8% (26 MHz
    oscillator).
- Upstream patches ready in `patches-lab/watchdog/` (binding + node in the dtsi).
- **THS (temperature sensor):** mainline's `sun8i_thermal` has neither A523 nor A733: it would mean
  porting a BSP driver → human gate.

## Traceability table (2026-11-30)

Block by block: what the BSP does, what the V1.10 schematic shows and where mainline stands. "Base B" =
the PR #17 DTS. Sources: `dados-0009/BSP.dts`, `dados-0009/mainline.dts`, schematic
(`~/a733-downloads/esquema/`, link in `docs/fontes.md`).

| block | BSP | schematic (page) | mainline | status | evidence / next step |
|---|---|---|---|---|---|
| AXP318W rails (37) | BSP voltages | p. 4 | same voltages; eldo1 1.075 V (decision 0004) | ok | item 1 above |
| aldo5/bldo4 (codec) | on | p. 12 (AC101) | off | out of scope | no AC101 driver |
| SWOUT1/SWOUT2 | `dc1sw1/2` | p. 4 | `swout1/2` | ok | only the name changes |
| UART0 PB9/PB10 | ok | p. 7 and 16 (40 pins) | ok | ok | lab console |
| SD (SMHC0, PF0–PF5) | ok | p. 15 | ok | ok | test root |
| eMMC/UFS (SMHC2) | okay | p. 9, socket | disabled | not applicable | human confirmed: no module |
| SPI0 + W25Q64JW | okay | p. 9 | no node | postponed | writing/reading flash = gate |
| Ethernet gmac0 + Maxio PHY (reset PH16) | rgmii, tx 12/rx 10 | p. 18 | `rgmii-id`, TX 2160 ps | ok (M2 open) | finding 0007; still need 24 h and 20/20 boots |
| EEPROM WP (PC7) | fixed regulator on | p. 19, Q10 inverts | `wp-gpios` active low | ok (mainline right) | item 3 above |
| LEDs PJ26/PJ27 | ok | p. 19 | ok | ok | — |
| Buttons | — | p. 19: POWKEY (PMIC), UBOOT/FEL, RESET | AXP318W PEK | ok | there are no buttons on the LRADC |
| LRADC0 / GPADC3–6 | okay | p. 6: BOOT-SEL, BOARD-ID, DDR-PARA dividers | no node | not applicable | only the boot ROM reads them; nothing to do |
| USB xHCI/DWC3 + combophy | ok | p. 14 | LAB only (`wifi-k`) | LAB hacks | finding 0008; become a patch after Alastair's series |
| VBUS PL2 / PM5 | fixed regulators | p. 14, U2/U5 SGM2576 | no node | **patch ready** (VBUS) | `patches-lab/usb-vbus/`; human review |
| EHCI/OHCI 0 and 1 | okay | p. 14/15 | disabled | **patch ready** (in VBUS) | 4 ports tested |
| Wi-Fi PM0/PM1 | always-on | p. 13 | LAB only | LAB DTS | gate approved; goes in with USB |
| Watchdog `2050000` | okay | — | no node | **patch ready** | `patches-lab/watchdog/`; reset ~9–10 s |
| THS `2522000` | okay | — | no driver | gate | porting a driver = human gate |
| Fan (pwm-fan) | `s_pwm0_7` on PL9 | p. 19, Q1 AO3416A | no A523/A733 PWM driver | blocked | depends on a PWM driver and on THS |
| PCIe + PERST PE13 / WAKE PE12 / POWER-EN PE11 | PERST/WAKE | p. 16, J3 | node without GPIO | M3 | no NVMe adapter |
| R-TWI2 PL4/PL5 | okay | p. 12 (AC101) | disabled | out of scope | audio |
| Audio, GPU, VE, NPU, video, IR | okay | — | no node | out of scope | SPEC: no graphical interface |

Conclusion: for "headless Debian", what is missing and fits without a new driver already has a
patch (VBUS+EHCI/OHCI, watchdog). The rest depends on a new driver (THS, PWM), on another author's
USB 3 series, or on M3 (PCIe).

## Next steps

1. Prepare the upstream VBUS patch (depends on Alastair D'Silva's USB 2.0 series, not yet applied
   in mainline).
2. ~~Traceability table~~ done (above).
3. Patch candidates (each with a lab test): EHCI/OHCI + VBUS, watchdog, THS.

## Limitations

- The mainline measured is the Wi-Fi LAB kernel, not the clean DTS of PR #17; its USB/combophy
  nodes are LAB.
- A snapshot of one instant: on/off states may change with use.
- Tools: `lab/testes/retrato.sh`, `lab/retrato-compara.py` (commit 9c37b68 and later).

## Update 2026-12-08: release kernel r6 vs the BSP (DOD-SAFE-01)

`lab/testes/retrato.sh` on the BSP (`logs/20261208-032441-seguro-retrato`) and on
`7.4.0-rc6-a733bringup-r6+` (`logs/20261208-032713-04667ef60d33`), compared with
`lab/retrato-compara.py` (`docs/achados/dados-safe01-20261208/compara.md`). AXP318W rails:

- **Voltage differences, both explained:** eldo1 1.075 V (BSP) vs 0.9 V (r6): the human's choice of
  the schematic value, decision 0018. dcdc5 (vdd-cpul) 0.84 vs 0.80 V: the A55 rail follows the
  current OPP on both kernels (CPU DVFS, decision 0016); at the time of each snapshot the A55 ran at
  different OPPs.
- **On/off only (same voltage):** r6 disables rails with no consumer in the mainline DT: aldo5
  (codec), bldo1 (pe-pk-mcsi), bldo4 (codec), cldo2 (HDMI), dcdc4 (GPU), dcdc8 and dldo6 (UFS).
  bldo5 (1.8 V, `VCC-PG`, schematic V1.10 p. 4) is not in the A7A DT, so mainline leaves it as the
  boot loader set it (on), while the BSP turns it off as unused.
- Every other rail: same voltage and state.
- Rows that differ only by name: the BSP's `dc1sw1`/`dc1sw2` are mainline's `swout1`/`swout2`; the
  BSP's `usb0-vbus`/`usb1-vbus` and `eeprom_wp` are fixed regulators outside the PMIC.

## Update 2026-12-08: release kernel r7 (eldo1 back to 1.075 V, decision 0019)

`7.4.0-rc6-a733bringup-r7+` (commit 2039efc, `logs/20261208-100221-2039efc198a2`), installed as the
trixie package and checked with `lab/run.sh --profile trixie out eldo1-read retrato`:

- `RESULT eldo1_read PASS 1075 mV (reg 0x3a = 0x17)`: the PMIC register itself holds the factory value.
- Comparison with the BSP snapshot: `docs/achados/dados-safe01-20261208/compara-r7.md`. This run's
  sysfs rows carry the mainline `regulator-name`s, so the rails are matched by name:
  `vcc09-lpddr5` (eldo1) 1075000 = BSP eldo1; `vcc-dram` (dcdc7) 1080000, `vcc-draml-vddq` (dcdc6)
  560000, `eldo-input` (dcdc9) 1240000, eldo2 800000 and the disabled aldo/bldo/cldo/dldo/eldo rails
  equal the BSP. `vdd-cpul` (dcdc5) 0.80 vs 0.84 V follows the A55 OPP (decision 0016), as on r6.
  bldo5 on/off is unchanged from r6 (explained above).
- The r7 snapshot has no DT node list (`DT nodes: r7 0`); the DT comparison of the r6 run above
  still applies, since r7 changes only the eldo1 limits.
- Result: every AXP318W voltage matches the BSP; differences are on/off only, all explained.
