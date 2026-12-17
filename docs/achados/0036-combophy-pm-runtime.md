# 0036 — Combo PHY probe enabled runtime PM twice ("Unbalanced pm_runtime_enable!") (#202)

Date: 2026-12-17. Every boot of r13 and of trixie-rc2 logs
`sunxi-cadence-combophy 6c00000.serdes: Unbalanced pm_runtime_enable!`.

## Cause

`sunxi_cadence_phy_probe()` (`drivers/phy/allwinner/sunxi-cadence-combophy.c`) runs the block
`pm_runtime_set_active(); pm_runtime_enable(); pm_runtime_get_sync();` twice in a row. The second
`pm_runtime_enable()` triggers the warning and the usage count ends at 2. The driver comes from Armbian
PR 10712 (patch 0050, still open), carried in our LAB profile patch 0032; the duplicate is in
Armbian's patch too (lines 6078–6084 of its 0050 at head 3db140c9fa).

## Fix

LAB profile patch 0044 keeps one block. Nothing else changes: the driver never calls
`pm_runtime_put*()`, so the PHY never runtime-suspends, before or after.

## Test (same r14 / rc2 boots as finding 0035; software reboots)

| boot | warning | `usb_enumerate` | `usb3_link` (USB 3 disk through this PHY) | oops |
|---|---|---|---|---|
| r14 #1 | 0 | PASS (4 disks) | PASS (1 SuperSpeed) | 0 |
| rc2 (control) | 1 | PASS (4 disks) | PASS (1 SuperSpeed) | 0 |
| r14 #2 | 0 | PASS (4 disks) | PASS (1 SuperSpeed) | 0 |

r14 also passed `eth`, `ths`, `cpufreq`, `bt`, `rtc`, `mac` and `memtester` (finding 0035).

## Not tested

PCIe (no device, NVMe waived); suspend/resume. A note for Armbian PR 10712 could point at the
duplicate; that is public, so it is left to the human.
