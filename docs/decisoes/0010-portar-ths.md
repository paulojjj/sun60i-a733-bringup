# 0010 — Port the A733 temperature sensor (THS) support

- **Date:** 2026-11-30
- **Decided by:** the human (gate "start porting a driver from the BSP", rule 2 of CLAUDE.md):
  "let's port it: it's important".
- **Context:** finding 0009. Mainline `sun8i_thermal` supports neither the A523 nor the A733.
  Without a temperature readout there are no thermal zones and, later, no fan control (PL9,
  `pwm-fan` in the BSP).

## Decision

- Do not port the BSP `sunxi_thermal.c` wholesale. Add the A733 as a `sun8i_thermal` variant **on
  top of the upstream A523 series** (Mikhail Kalashnikov, v6,
  https://patch.msgid.link/20260913145527.18148-1-iuncuim@gmail.com). Values (conversion formula,
  eFuse offsets, sensors) come from the BSP, with the source cited. Issue #25.
- Sending upstream remains a human gate. The human review happens at the end of the DTS work
  (plan 0001, phase 6).
