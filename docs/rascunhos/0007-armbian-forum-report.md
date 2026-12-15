# Draft 0007: community report on the Armbian forum (DOD-DOC-03, SPEC M4)

Status: **DRAFT, NOT POSTED.** Posting is a human gate (CLAUDE.md rule 2): the human posts it from
their own account, or authorizes this exact text. Issue #57.

Open decisions for the human before posting:
1. **Repository visibility:** made public by the human's decision on 2026-12-14 (fork PR workflows need
   approval for all external contributors, because CI runs on the lab's self-hosted runner).
2. **Where.** Suggested: the Armbian forum thread/board for the Radxa Cubie A7A (or the "Allwinner
   sunxi" board), as a reply if a Cubie A7A thread exists. To be checked by the human (agents do not
   browse or post on forums).
3. Mention of the Wi-Fi firmware licence question (radxa-pkg/aic8800#109) is included because it is
   public already; remove it if preferred.

Every number below is from a manager-approved record (finding or DoD matrix row, cited in brackets
for the reviewer; the brackets are not part of the post).

---

**Title:** Radxa Cubie A7A (Allwinner A733) on a mainline-based 7.4 kernel: status report

Hi all,

Here is a status report from running Debian 13 (trixie), headless, on a Radxa Cubie A7A V1.10 with a
mainline-based kernel instead of the vendor 5.15 BSP. Maybe useful for the Armbian `sun60iw2` edge
work.

**Kernel:** v7.4-rc6 + sunxi/for-next (the A733 + Cubie A7A device tree that Chen-Yu applied for
7.5) + the pending A733 series from the lists: AXP318W, GMAC210 (Jerome Brunet), pinctrl IRQ banks,
8250_dw UART, sun4i-usb PHY v4 and USB 2.0 host v3 (Alastair D'Silva), Alastair's USB 3.0/PCIe v1,
and a few local patches (GMAC0 node, A733 THS, watchdog, CPU PLL). [finding 0029, upstream-state.md]

**What works, measured against the vendor BSP on the same board:**
- Ethernet (Maxio PHY, RGMII): 600 s `iperf3 --bidir` TX 915 / RX 912 Mbit/s, 98 % of the BSP, with the
  eth0 IRQs moved off CPU0. [DOD-ETH-03, finding 0015]
- USB: USB 3 port at 5000M, disk reads 109-125 % of the BSP; the lower USB-A port's USB 2.0 side via
  EHCI1. [DOD-USB-01, finding 0029]
- Wi-Fi/BT (AIC8800D80 on USB): out-of-tree driver built per kernel; 5 GHz association on 56/56 boots,
  1 h runs and a 24 h soak without hangs. [DOD-WIFI-01/02]
- Temperature sensors: 5 THS zones, within ~2 °C of the BSP (A733 THS driver of ours, on top of the
  A523 THS series). [DOD-THERM-01]
- CPU frequency scaling: works with a local, not-yet-upstream A733 CPU PLL driver and OPP tables using
  this board's BSP voltages (A55 up to 1794 MHz, A76 up to 2002 MHz), with thermal throttling.
  [docs/limitations.md "CPU frequency scaling", decision 0016, #89; checked live on r13 2026-12-14:
  cpufreq-dt policy0 max 1794000, policy6 max 2002000]
- 24 h mixed soak (CPU, Ethernet, Wi-Fi, SD and USB I/O): no oops/hang, peak 90.6 °C; the BSP under
  the same load peaked at 91.3 °C and hung after ~80 min. [DOD-STAB-01/04, findings 0025/0026]
- Boot: 20/20 cold boots and 20/20 warm reboots. [DOD-BOOT-02/03]

**Does not work yet / needs care:**
- PCIe/NVMe: not tested (no adapter here); fan: needs an A733 PWM driver.
- Wi-Fi firmware has no redistribution licence yet (asked in radxa-pkg/aic8800#109), so images must
  pull Radxa's `aic8800-firmware` package.
- Antenna placement matters: with the antenna in its original spot, the radio caused DRAM bit errors
  in memtester; moving it a few cm away fixed it. [finding 0008]
- With a USB-serial adapter attached, its TX line back-powers the board: after a power cut it may not
  start until the adapter's TX is held low. [finding 0003, #10]

**Upstream:** we sent a Tested-by for Alastair's USB 2.0 host v3 on the A7A and a small patch adding
the A733 watchdog node; more (A733 THS) once the A523 THS series lands.

Scripts, the patch queue and the test logs: https://github.com/paulojjj/sun60i-a733-bringup

Feedback and reports from other A7A/A7S/A7Z owners are welcome.
