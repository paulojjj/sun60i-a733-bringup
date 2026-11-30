# 0002 — Kernel base: v7.2.7 + Armbian PR #10712 queue

Date: 2026-11-29 · Proposed by: Claude · **Human approval: pending (merge of this PR)**

> **Superseded by [0003](0003-base-sunxi-for-next.md)** (base B: sunxi/for-next + upstream series),
> if the PR for 0003 is approved. The `vendor/armbian-pr10712` queue stays as a reference.

## Context

Options evaluated for the base:

1. **Nick A's tree ("Mainline V0.1" image)** — it is a custom 6.18
   (`NickAlilovic/allwinner-linux-6.18`) with the Allwinner BSP drivers grafted in
   (patches of 330–380 KB of "BSP support files"). Good for using, bad for upstream: the fixes
   made there are of no use to the official kernel.
2. **Mainline + lore series via `b4`** — the "pure" path, but we would have to locate and
   order ~10 series by hand, in different versions, and Ethernet and PCIe exist in none of them.
3. **v7.2.7 + Armbian PR #10712 queue** (Alastair D'Silva, Oct 2026) — 56 upstream-style patches
   that already gather the lore series **and** bring A733 Ethernet (GMAC210 in
   `dwmac-sun55i`, with TX-delay extension), PCIe (combo PHY + DesignWare), AXP318W, MMC, UART,
   DMA, thermal and `sun60i-a733.dtsi`. Validated by the author on the Orange Pi 4 Pro (same SoC).

## Decision

Option 3: Linux **v7.2.7** + 52 patches from PR #10712 (excluding NPU, crypto, defconfig and the bulk
BSP import), with the Armbian edge 7.2 config as the starting point.
Verified on 2026-11-29: the 52 patches apply cleanly on v7.2.7.

## Consequences

- The project's work shifts from "writing drivers" to **describing the Cubie A7A** (the board's
  device tree) and **validating** Ethernet/PCIe on it. This greatly reduces M3 and M5.
- Our first patch will be `sun60i-a733-cubie-a7a.dts`. It includes **AXP318W regulators
  and voltages** → it is a human gate: every value must come from the Radxa schematic / BSP DT and be
  checked by the manager and by you before the first boot.
- Boot continues through Radxa's factory U-Boot (safe kernel). The PR's mainline U-Boot/TF-A
  are left for after M2.
- Natural contribution: `Tested-by` and the Cubie A7A DTS for the PR author and for the lists.
- Review the queue when the PR is updated (`scripts/import-armbian-pr.sh`).
