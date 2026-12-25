# 0031 — Cubie A7Z: Wi-Fi enables (PM0/PM1) in the LAB device tree

Date: 2026-12-25. Decided by: the human (regulator gate, CLAUDE.md rule 2), in the chat.

## Context
The A7Z has no Ethernet: the on-board FCU760K (AIC8800D80) on USB1 is its only network. The USB part
is upstream work (Alastair D'Silva's USB 2.0 host v3 8/8, `series.txt` item 12). Neither our base nor
the series we carry describes the two GPIOs that power the module.

- Schematics V1.10, V1.11 and V2.00, pages 7 and 11, have the same circuit: PM0 (`USB_WIFI_PWR`)
  switches DCDC1 to `WIFI_3V3` through Q9/Q8; PM1 (`WL-REG-ON`) drives `CHIP_EN`. Both active high.
- The vendor device tree of the board (kernel 6.6.98-8-aw2511) has the same: `wifi_power_en` and
  `wifi_chip_en`, 3.3 V, active high, always on, 1 ms.

## Approved
Test kernel only: two always-on `regulator-fixed` nodes, PM0 supplied by dcdc1 and PM1 by the PM0 node
(`profiles/release/patches/0045`). Same as the A7A (decision 0007). No PMIC voltage changes.

## Booting (separate approvals, same day, in the chat)
This approval did not cover booting. The human then approved, each time with the risk of a hang explained:
1. the first boot of our kernel on the A7Z;
2. a reboot to the vendor system and back, for the Wi-Fi comparison;
3. after the plug was moved to the A7Z: power cuts through the plug and the reboots needed to find and fix
   the reboot hang and to look into the Wi-Fi send rate.

## Not approved here
CPU voltages/OPPs, any other rail, sending anything upstream.

## Board under test
PCB V1.10 (silkscreen, photo by the human, 2026-12-25). The upstream DTS describes V1.11: on V1.10
BLDOIN comes from SWOUT2 and CLDOIN from PS. This is left as upstream for the first boot.
