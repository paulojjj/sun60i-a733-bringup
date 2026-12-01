# 0005 — Wi-Fi: mainline diagnostic kernel with KASAN, USB and an out-of-tree aic8800 driver

- Date: 2026-11-30
- Decided by: the human, in the conversation on issue #21 ("1"), among four paths proposed in finding 0008.
- Gate released: build Radxa's AIC8800 driver (out of tree) against our mainline kernel.
  This is the "start porting a BSP driver" gate (CLAUDE.md, rule 2).

## Context

Finding 0008 showed that the aic8800 driver (4.0 and 5.0) corrupts memory on the BSP 5.15 kernel, but
**only while the radio is operating**. The BSP has no way to find the culprit: its KASAN is HW_TAGS, which needs
MTE, and the A733 has no MTE. It also has no KFENCE or SLUB_DEBUG.

## Decision

Build a **diagnostic** kernel (it does not replace base B and does not go upstream):

- worktree `../wt/wifi-k`, branch `wifi/kasan-usb`, on top of the tested base B (`6330b60ee`);
- Alastair D'Silva's series: PCIe + Combo PHY (20261125062948.1234677), USB 3.0
  (20261127073231.1776847, **without** patch 7/11, the Combo PHY USB3 mode, which does not apply on top of
  the PCIe series we have) and USB 2.0 host (20261127100808.2292229). The OrangePi patches and
  the documentation-only hunks that do not apply are left out;
- `pck600` node (unpublished prerequisite): `reg` from the BSP DT (`pck-600@7060000`, 0xb000) and
  clock `CLK_BUS_R_PPU`, the only PPU gate in the mainline r_ccu, following the same pattern as the A523;
- board DTS (LAB-ONLY): DWC3 in **high-speed** host mode with only the USB 2.0 PHY. The Wi-Fi is a
  USB 2.0 device behind the board's hub (BSP: `usb 1-1.4 ... using xhci-hcd`). **No**
  VBUS regulator (`usb1-vbus`, PM5 in the BSP): touching `regulator-*` is still a gate. If the
  hub does not show up without it, we ask for the gate;
- configuration `config/lab-wifi-kasan.config.lab`: inline KASAN_GENERIC, KFENCE, SLUB_DEBUG,
  DEBUG_LIST, USB DWC3/xHCI and PHYs. The `.lab` extension makes the standard `build.sh` ignore the file;
- driver `aic8800-usb` 5.0+git20260123-11 (source from Radxa's `.deb`), built out of tree
  against `../wt/build-wifi`.

## Limits

- KASAN catches invalid writes made **by the CPU**. Corruption by **DMA** (the USB controller
  writing into an already freed buffer) does not show up in KASAN. If nothing shows up and the corruption
  persists, that weighs in favor of DMA or an electrical problem.
- The test kernel in `/boot/teste` is replaced by this one. To go back to the validated base B,
  just reinstall `out/` (`lab/deploy.sh out`).

## Note (2026-11-30, PR #23 review)

The LAB DTS enables the `serdes@6c00000` node with `serdes1v8-supply = <&reg_cldo5>`. This only declares the
consumer of a rail that already exists; the cldo5 voltage does not change (finding 0009: 37 rails with the
same voltage as the BSP).
