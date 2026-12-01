# DTS source library

Every source used to justify a DTS value. Plan: `docs/planos/0001-dts-confiavel.md`.
Documents under NDA or of doubtful origin: only a reference and hash, never the file in the repository.

## Chips mounted on the board

| Component | Identification | How it was identified | Datasheet |
|---|---|---|---|
| SoC | Allwinner A733, marking `MX-HN3` / `R2269AA C5FF2` | Photo (`docs/fontes-fotos/frente.jpg`) | to be found |
| Memory | LPDDR5, 8 GiB, 1800 MHz. Marking: "CA8" logo + `AG439301300A3` + 2D code (confirmed on zoom, `memoria-zoom.png`). **Manufacturer not identified** (web search found nothing) | Photo (`frente-memoria-phy.jpg`); boot0 log (`docs/achados/0003-m0-lab.md`) | **still to be identified** |
| PMIC | X-Powers AXP318W, `QB022BA 9C51` | Photo; schematic V1.10 | to be found |
| Ethernet PHY | Maxio MAE0621A-Q3C, lot 2443, ID `0x7b744412`; 25 MHz crystal next to it | Photo; ID read over MDIO (BSP); `patches/0005` | to be found |
| Wi-Fi/BT | **Quectel FCU760K** module (`FCU760KAAMD`, FCC ID `XMR2023FCU760K`), with the AIC8800D80 inside (USB `a69c:8d80` → `a69c:8d81`) | Photo; `lsusb` (`docs/achados/0008-wifi-bsp/`) | Quectel hardware manual, to be found |
| USB 2.0 hub | **Terminus FE1.1s** (`1a40:0101`), 12 MHz crystal; on the back side | Photo (`verso-hub-codec.jpg`); `lsusb` | to be found |
| SPI flash | **Winbond W25Q64JW** (`25Q64JWIQ`, 64 Mbit, 1.8 V), lot 2448 | Photo | to be found. Writing to it is a human gate |
| Audio codec | X-Powers AC101, on the back side | Photo; regulator `vcc-ac101-codec` (aldo5) | to be found |
| Connectors without a chip | eMMC module, UFS module, CSI, DSI, PCIe (FPC), fan, RTC, PoE, POWER and UBOOT buttons | Photo | — |

## Documents

| Document | Revision | Origin | SHA-256 | Public | Supports |
|---|---|---|---|---|---|
| Radxa Cubie A7A schematic | V1.10 | https://dl.radxa.com/cubie/a7a/docs/hw/radxa_cubie_a7a_v1.10_schematic.pdf | to be recorded | yes | wiring, GPIOs, regulators |
| BSP DT (extracted from the board) | BSP kernel 5.15.147 | `docs/achados/0004-bsp/21-dt-completo.dts` | — | yes | registers, IRQs, reset timings |
| V1.10 board photos (front/back) | 2026-11-30 | `docs/fontes-fotos/` | in the file itself | yes | chip identification |
| Snapshot of the running BSP | 2026-11-29 | `docs/achados/0004-bsp/` | — | yes | real voltages, clocks and pins |
