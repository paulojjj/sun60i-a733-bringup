# Radxa Cubie A7A V1.10: board components (front and back)

Annotated photos of the board used in the lab (#211). Raw photos: `docs/fontes-fotos/frente.jpg` and
`docs/fontes-fotos/verso.jpg`, taken 2026-11-30.

Sources for each identification:
- **marking**: text printed on the part, or silkscreen on the board;
- **DT**: the device tree of the running board (trixie-rc3, 2026-12-19);
- **schematic**: Radxa Cubie A7A V1.10 schematic (`radxa_cubie_a7a_v1.10_schematic.pdf`, kept outside
  the repository);
- **finding**: a finding in `docs/achados/`.

"Likely" marks an identification from position and the schematic, without a readable marking.

## Front

![Front, annotated](fontes-fotos/annotated/front-annotated.jpg)

| # | Part | What it does | Source |
|---|---|---|---|
| 1 | Allwinner A733 SoC | 6× Cortex-A55 (cpu0-5, up to 1794 MHz) + 2× Cortex-A76 (cpu6-7, up to 2002 MHz), GPU, both Ethernet MACs (GMAC0 used, GMAC1 disabled), USB, PCIe, HDMI | marking; DT; finding 0004 |
| 2 | LPDDR5 RAM ("CA8") | main memory | marking; schematic |
| 3 | Maxio MAE0621A | Gigabit Ethernet PHY (between GMAC0 and the RJ45) | marking; finding 0004 |
| 4 | RJ45 | wired Ethernet jack | — |
| 5 | X-Powers AXP318W | PMIC: board and CPU supply rails (CPU rails 0.80-1.05 V) | marking; finding 0006 |
| 6 | Winbond W25Q64JW | 8 MB SPI NOR flash | marking; schematic |
| 7 | Quectel FCU760K | Wi-Fi/Bluetooth module (AIC8800) | marking |
| 8 | USB-A stack next to the RJ45 | top: USB 2.0; bottom: USB 3.0 | finding 0009 (schematic) |
| 9 | USB-A stack J4 | two USB 2.0 ports behind the FE1.1s hub | finding 0009 |
| 10 | HDMI | display output | silkscreen "HDMI TX" |
| 11 | USB-C | 5 V power input | silkscreen "5V IN" |
| 12 | 40-pin header | GPIO and other low-speed signals | — |
| 13 | PoE header | 4 pins for an optional PoE module | silkscreen "POE" |
| 14 | Fan connector | | silkscreen "FAN" |
| 15 | RTC battery connector | no battery fitted in the lab | silkscreen "RTC" |
| 16 | Audio jack | | — |
| 17 | DSI connector | display panel | silkscreen "DSI" |
| 18 | PCIe FPC connector | for an NVMe adapter | silkscreen "PCIE" |
| 19 | POWER button | | silkscreen "POWER" |
| 20 | UBOOT button | function not checked | silkscreen |
| 21 | 26 MHz crystal | main SoC reference clock (`hosc`), source of the CPU, DRAM and peripheral PLLs | marking "26.000 MHZ"; DT `clock-hosc` = 26000000 |
| 22 | 32.768 kHz crystal ("T511A") | SoC low-speed clock (`osc32k`) | DT `clock-osc32k` = 32768; same marking as the RTC crystal on the back |
| 23 | 25 MHz crystal | PHY reference clock | marking |
| 24 | Inductors | parts of the PMIC DC-DC converters | package shape (markings not read) |
| 25 | U.FL connector | Wi-Fi/BT antenna | — |

Not identified: a small unmarked chip below the PHY, a SOT-23 marked "AGLX" next to the fan
connector (probably the fan switch, not checked) and a SOT-23 marked "KL3" next to the RTC battery
connector.

## Back

![Back, annotated](fontes-fotos/annotated/back-annotated.jpg)

| # | Part | What it does | Source |
|---|---|---|---|
| 1 | X-Powers AC101 | audio codec (no mainline driver) | marking; finding 0009 |
| 2 | Terminus FE1.1s | USB 2.0 hub: J4 ports and the Wi-Fi module (hub port 4) | marking; finding 0009 |
| 3 | 12 MHz crystal | hub clock | marking |
| 4 | eMMC and UFS module connectors | optional storage module (empty in the lab) | silkscreen |
| 5 | HYM8563 + 32.768 kHz crystal | board RTC (`rtc-hym8563`) | schematic (the only 8-pin part next to a 32.768 kHz crystal) |
| 6 | microSD slot | boot card | — |
| 7 | CSI connector | camera | silkscreen "CSI" |
| 8 | HDMI filters and ESD protection | common-mode filters (MCZ1210) and ESD array (ESD73034D) | schematic; position next to the HDMI connector |
| 9 | DSI backlight supply (likely) | SY7203 boost converter with its inductor | schematic (DSI page); position behind the DSI connector |
| 10-12 | Through-hole pins | RJ45, USB 2.0 + 3.0 stack, J4 | mirror of the front |
| 13 | Audio jack body | | — |

In the schematic but not located on the photo: the SGM2576 USB VBUS switches, the SY8089A 0.8 V
converter for the UFS module and the 24C16 EEPROM. The back photo is too soft to read the small
markings; a closer photo would settle them.
