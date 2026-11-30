# 0001 — Initial clues about Ethernet (before M1)

Date: 2026-11-29. Source: user reports (not verified by us). They serve to guide
M1/M3, not as confirmed fact.

## Reports on mainline 6.18

- A7S: onboard Ethernet came up at only **100 Mbps** (Armbian forum, 2026-10-09).
- A7A: **DMA reset** failures and "Hw setup failed" (Armbian forum, 2026-09-20).
- May 2026: link flapping and no ping on a 6.18.19 build; it was later found that the driver was not
  enabled in the config, which was fixed by Nick A.

## Report on BSP 6.6

- awesome-radxa-a733: the gigabit NIC needs an adjustment of the **RGMII tx-delay**; the factory
  value `12` corrupts transmitted frames (PPPoE does not complete discovery).
- Rabs9/radxa-cubie-a7a-kernel announces a "gigabit ethernet fix" in 6.6.98.

## Hypotheses for M3 (to be tested, one at a time)

1. Wrong TX/RX RGMII delay in the mainline DT (or `phy-mode` `rgmii` vs `rgmii-id`).
2. Ethernet clock (EMAC/GMAC, 125 MHz / PHY ref.) with a different parent or frequency than the BSP
   — depends on the CCU series under review.
3. PHY reset/power (reset GPIO, `phy-supply`) missing or with wrong timing.
4. GMAC configuration register (syscon) with a value different from the BSP.

## First collection in M1

On the BSP and on mainline: `dmesg`, `ethtool eth0`, `ethtool -S eth0`, `/sys/kernel/debug/clk/clk_summary`,
`/proc/device-tree/.../ethernet@*` (all properties), PHY ID (`/sys/bus/mdio_bus/devices/*/phy_id`).
