# 0008 — VBUS regulators for the USB-A ports (PL2/PM5)

- **Date:** 2026-11-30, ~18:30
- **Decided by:** human (regulator gate, CLAUDE.md rule 2), approved in the conversation.
- **Context:** finding 0009, Phase 1. On mainline, PM5 stays off and, with the 100 kΩ pull-down on
  U5's EN (schematic V1.10 p. 14), the top USB-A and J4 get no 5 V.

## What was approved

- Test in the lab, test kernel only (entry `teste-usbvbus`, separate DTB), two 5 V
  `regulator-fixed`: `vcc5v0-usb30-otg` (PL2) and `vcc5v0-usb20` (PM5), active high,
  as `vbus-supply` of `usbphy`, with EHCI1/OHCI1 enabled.
- Prepare the upstream patch (`patches-lab/usb-vbus/`).

## What was not approved

Sending to the mailing lists (a separate gate; the human reviews and sends).

## Note (PR #24 review)

The PM5 regulator (`vcc5v0-usb20`) is `regulator-always-on`, with no consumer: the ports it
powers sit behind the FE1.1s hub, which has no node in the DT. The PL2 one is the `usb1_vbus-supply` of
`usbphy`.
