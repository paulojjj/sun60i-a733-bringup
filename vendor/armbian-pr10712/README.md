# Armbian PR #10712 patch queue

- Origin: https://github.com/armbian/build/pull/10712
  (Alastair D'Silva, "sun60iw2: Add Allwinner A733 SoC and Xunlong Orange Pi 4 Pro support")
- Imported commit: `3db140c9fa4b6292723f19ab053095516ae0ae41` (2026-10-07)
- Source directory: `patch/kernel/archive/sun60iw2-7.2/`
- Base: Linux **v7.2.7** (stable)
- Imported on 2026-11-29. The 52 patches apply cleanly on v7.2.7 (`git am --3way`).

They are mostly the A733 series under review on the kernel lists (clocks/CCU,
RTC, pinctrl, DMA, UART, AXP318W, MMC, thermal) plus Ethernet drivers (GMAC210 via
`dwmac-sun55i`, with a TX-delay extension) and PCIe (Cadence combo PHY + DesignWare controller).
Original authorship is kept in the `From:` headers of each patch (GPL-2.0).

## Deliberately excluded

| Patch | Reason |
|---|---|
| 0052 crypto CE v5 | out of scope |
| 0053 NPU VIP9000 | out of scope (1.3 MB) |
| 0055 orangepi4pro_defconfig | we use `config/` |
| 0056 Allwinner platform import | bulk BSP (2.4 MB), not upstream style |

## Updating

Do not edit these files. To bring in a new version of the PR, use
`scripts/import-armbian-pr.sh <commit>` in a dedicated PR (base change = human gate).
