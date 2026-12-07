# 0015 — USB 3 LAB workarounds ship in the trixie release kernel

- **Date:** 2026-12-07 (record of earlier decisions; nothing new is decided here)
- **Decided by:** the human, in two steps:
  - 2026-11-30 05:30: options "c" and "a" approved (finding 0008, section "USB working on
    mainline"): find where the xHCI hangs (c) and bring up the combo PHY in USB 3 mode with the
    Armbian driver (a);
  - 2026-12-06: decision 0012, D9 (accepted): "LAB-only items may ship if listed in DOC-02".
- **Context:** DOD-KERN-02 needs a decision record for every LAB-only change in the release kernel.
  Three of them had only findings: the Armbian combo PHY driver, `dwc3.lab_bgr` and
  `dwc3.lab_softrst` (`profiles/release/patches/0032`, PR #77).

## Decision

The release kernel keeps, as LAB-only (`profiles/release`, listed in DOC-02 / #57):

| Change | Why it is still needed | Evidence |
|---|---|---|
| Armbian Cadence combo PHY driver + `serdes@6c00000` (cldo5 1.8 V), `CONFIG_PHY_SUNXI_CADENCE_COMBOPHY_LAB` | USB 3 pipe clock: without it the xHCI HCRST times out; the upstream series has no USB 3 mode we can apply (Alastair's USB 3.0 v2 7/14 needs an unpublished PCIe revision) | finding 0008; finding 0011 retest |
| `dwc3.lab_bgr`: `USB3P1_BGR = 0x00030010` (the BSP value) | the Armbian value `0x00330033` leaves HCRST hung (`can't setup: -110`) | finding 0008; finding 0011, entry `teste-dwc3.labbgr` |
| `dwc3.lab_softrst`: host-only soft reset as the BSP | the DCTL soft reset does not clear | finding 0008; finding 0011, entry `teste-dwc3.labsoftrst` |

Both `dwc3.*` switches default to on and can be turned off from the kernel command line.

## Consequences

- They stay LAB-only: not proposed upstream as they are. The upstream path is a proper USB 3 mode in
  the combo PHY driver plus the `USB3P1_BGR` setup (finding 0008, "Possible upstream contribution";
  sending is a human gate).
- Re-check on every new revision of Alastair's series (#72).
