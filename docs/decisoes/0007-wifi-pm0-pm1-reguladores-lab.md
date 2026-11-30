# 0007 — Wi-Fi regulators (PM0/PM1) in the LAB DTS

- **Date:** 2026-11-30, ~06:10
- **Decided by:** human (regulator gate, CLAUDE.md rule 2), approved in the conversation after
  the photo that confirmed the V1.10 board.
- **Context:** finding 0008. With USB working on the LAB mainline, the Wi-Fi module did not show up.
  In the BSP, `wifi_power_en` (PM0) and `wifi_chip_en` (PM1) are fixed always-on regulators, active
  high; schematic V1.10 p. 13.

## What was approved

- LAB DTS only (`../wt/wifi-k`, test kernel): two `regulator-fixed` — `wifi-power-en`
  on `<&r_pio 1 0>` and `wifi-chip-en` on `<&r_pio 1 1>`, active high, always-on,
  `vin-supply` = dcdc1.
- Result: the module enumerates (`1-1.4 a69c:8d80`), commit 0c4d3bd.

## What was not approved

Sending upstream (sending is a separate gate) and touching other rails.
