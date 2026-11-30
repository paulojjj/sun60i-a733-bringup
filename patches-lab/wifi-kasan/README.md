# Wi-Fi diagnostic kernel (decision 0005, issue #21) — LAB, outside the default build

Apply on top of base B **with patches 0001–0006** (`../wt/work-b/linux` @ `6330b60ee`), in this order:
Alastair D'Silva's series (PCIe + Combo PHY; USB 3.0 without patch 7/11; USB 2.0 host), already with the
context adjustments, plus the LAB patch for the A7A DTS. Config: `out/config` +
`config/lab-wifi-kasan.config.lab`. Generated with `git format-patch` from branch `wifi/kasan-usb`.

State (2026-11-30 02:25): it builds, but DWC3 did not come up. **Solved at 05:45** (finding 0008):
USB 3.1 needs `USB3P1_BGR = 0x00030010`, the Armbian 0050 Combo PHY driver and the
BSP's host-only soft reset. At 06:10 Wi-Fi enumerates (PM0/PM1, decision 0007).

**Kernel used in the memtester/iperf tests (finding 0008, 11-30 12:00–17:00):** build `#11`
(`7.4.0-rc1-a733bringup-kasan+`, 11-30 06:55), Image sha256 `a0f171de81225d4f…`
(`../wt/out-wifi-dma32/Image` = `../wt/build-wifi/arch/arm64/boot/Image`). Source = branch
`wifi/kasan-usb` @ `8f7ee9cf8` **plus** the unversioned diff `LAB-kernel11-drivers-20261130.diff`
(drivers: DWC3/xHCI/combophy/dma-32bit; files unchanged since 06:54). The worktree DTS changed
afterwards (test DTBs per extlinux entry); the current state is in `LAB-dts-atual-20261130.diff`.
