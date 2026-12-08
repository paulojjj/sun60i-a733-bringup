# 0008 — Wi-Fi AIC8800D80 (USB) on the BSP kernel: the driver freezes the board

Issue #21. Date: 2026-11-29, 23:15–23:42 (UTC-3). Kernel: Radxa BSP `5.15.147-10-a733`.
Driver: DKMS from the Radxa image (`/lib/modules/5.15.147-10-a733/updates/dkms/aic*_usb.ko.xz`).
Command: `ENTRY=3 lab/run-seguro.sh wifi-bsp 1500` (script `lab/testes/wifi-bsp.sh`).
Full log (outside the repo): `logs/20261129-231555-seguro-wifi-bsp/`. Serial excerpt:
`0008-wifi-bsp/serial-teste.txt`.

## How it was tested

- Entry 3 "wifi" in extlinux (`lab/prep-wifi-entry.sh`). It is "seguro" without
  `module_blacklist=aic8800_fdrv,aic_load_fw,aic_btusb`. `/etc/modprobe.d/lab-sem-aic8800.conf`
  still blocks automatic loading, so only what the script asks for with `insmod` gets loaded.
- One module at a time, with a 15 s wait and the dmesg captured after each one. Bluetooth
  (`aic_btusb_usb`) was **not** loaded.
- Backup of the root before the test: `~/a733-backup/20261129-230038/raiz.tar.gz` (1.8 GB, `gzip -t` ok).

## Result

| Step | Result |
|---|---|
| Chip on USB before the driver | `a69c:8d80 aicsemi AIC Wlan` (charger mode) |
| `aic_load_fw_usb` | ok: identifies **AIC8800D80**, sends the firmware from `/lib/firmware/aic8800_fw/USB/aic8800D80/` (`fmacfw_8800d80_u02.bin`, `rd_version_val=06090101`); the chip reconnects as `a69c:8d81 AICSemi AIC 8800D80`. The "probe ... failed with error -1" messages on 8d81 come from the loader itself, which only serves 8d80. |
| `aic8800_fdrv_usb` | `insmod` rc=0, `ieee80211 phy0` registered ("PERMISSIVE CUSTOM REGULATORY RULES") and then **total freeze** in under 15 s |
| Scan / connection / throughput | never got to run |

After `phy0` was registered (52.3 s) the serial shows **nothing more**: no oops, no panic, no
script output. The board stops answering ping, and `panic=10` does not reboot it, which indicates
a hang without a panic. The boot journal never reached the disk. The board only came back with a power
cut (`run-seguro.sh`, 23:41). Afterwards, on the safe kernel: no ext4 errors and extlinux.conf intact.

## Conclusion

- The hardware responds: the chip enumerates, receives the firmware and restarts in Wi-Fi mode.
- The freeze is caused by the **Radxa Wi-Fi driver (`aic8800_fdrv`) on the vendor's own kernel**. It
  repeats without Bluetooth and without the graphical interface, which confirms the hypothesis of finding 0003.
  Porting this driver to mainline as it is does not solve it.
- It is not yet known **what** inside fdrv hangs: radio initialization, USB IRQ/URB, or
  something that userspace triggers on seeing `wlan0` (NetworkManager/udev). Possible next tests:
  load with NetworkManager stopped; module parameters (`modinfo`); a kernel with
  `softlockup_panic`/`hung_task_panic` and `sysrq` over the serial to get a backtrace.

## Pitfall found

Cutting power right after editing `/boot/extlinux/extlinux.conf` made U-Boot read the old
version: it reads ext4 without replaying the journal. `run-seguro.sh` now runs `sync` on the board before
every cut, and `prep-wifi-entry.sh` also runs `sync` at the end.

## Research (2026-11-29, 23:50)

- **Version installed on the board:** `aic8800-usb-dkms` and `aic8800-firmware` `4.0+git20250410.b99ca8b6-2`
  (April 2025; module `version 6.4.3.0`). This comes from the Radxa image.
- **Newest Radxa version:** `5.0+git20260123.5f7be68d-11`, published on 2026-11-09
  (https://github.com/radxa-pkg/aic8800/releases). Relevant commits since the installed one:
  "fix: avoid usb reboot hang after suspend" (PR #95, Jul 2026); "usb: fix set_monitor_channel
  guard for 6.12.101+"; "fixing building on kernel 7.4" (e31c031, Nov 2026). None mentions a
  freeze when loading fdrv. PR #113 (draft) recovers USB firmware that stops
  responding, but only for the DC/DW variants.
- **Mainline:** there is no AIC8800 USB driver in the kernel. The only known effort is an RFC for an
  **SDIO** driver on linux-wireless (Jul 2026), not merged. Community drivers for the D80 USB:
  shenmintao/aic8800d80 and forks (for example Xanderful/aic8800d80, for kernel 6.15+).
- The Armbian forum (Cubie A7A topic) blocks automated access (HTTP 403) and was not read.
- **Next test:** install version `5.0+git20260123-11` (script `lab/instala-aic8800.sh`) and
  repeat `wifi-bsp`. Since it already builds on 7.4, it also serves as a starting point for mainline.

## Driver 5.0+git20260123-11 (2026-11-30, 00:05–00:22)

Installed with `lab/instala-aic8800.sh` (DKMS on the board; `srcversion` AAA9AA416FE052C8DC1FFA7, previously
CB3B06D69242056CD68DC72). Four rounds of `ENTRY=3 lab/run-seguro.sh wifi-bsp`:

| Round (log) | NetworkManager | How far it got | End |
|---|---|---|---|
| 000547 | on | wlan0, scan (24 networks), connection on 5.7 GHz HE 80 MHz (rx 360 / tx 144 Mbit/s, −57 dBm), **download 94 Mbit/s** | stopped during iperf; the watchdog reported a hang, but the route to the VM via wlan0 broke the ping (may have been a false positive) |
| 001059 | on | wlan0, scan | connection FAIL: race with the saved NM profile (fixed); **no hang** |
| 001403 | on | `phy0` registered | **froze ~1 s after insmod**, no oops (heartbeat stopped) |
| 001743 | **stopped** | wlan0, scan, start of connection (wpa_supplicant) | **oops + panic at 76 s** (`0008-wifi-bsp/oops-v5-sem-nm.txt`) |

The new driver **works** when it does not hang, but the hang persists, intermittently. Stopping
NetworkManager does not fix it.

### The oops (round 001743)

- CPU 3 in idle, timer broadcast IPI: `ipi_handler → tick_receive_broadcast →` call to
  `pc = 0xfffa800008105f00`, "address between user and kernel address ranges", IABT.
- The valid address would be `0xffff800008105f00` (a kernel function). Difference: byte 6 went from
  `ff` to `fa`, i.e. **two bits cleared** (bits 48 and 50) in a function pointer
  (`clock_event_device->event_handler`). It is memory corruption, far from the driver, like the M0
  panics (finding 0003) in the mmc path.
- Hypotheses still open: (a) the driver writes outside what is its own (for example clearing flag bits
  at an already freed address); (b) electrical instability when the radio operates. The "cleared
  bits" pattern is compatible with (a), but that proves nothing.
- The BSP kernel has `CONFIG_KASAN_HW_TAGS=y`, which needs MTE, and the A733's Cortex-A76/A55 have no
  MTE. There is no KFENCE nor SLUB_DEBUG. It is **no use** for finding who corrupts. A
  mainline kernel built by us with `KASAN_GENERIC` would work, after USB (Alastair's series) and
  the 5.0 driver, which already builds on 7.4.

### New tools
- Serial heartbeat every 20 s during the tests (`run.sh`, `run-seguro.sh`). The watchdog only reports a
  hang if not even the heartbeat shows up.
- `wifi-bsp.sh`: `WIFI_SEM_NM=1` (stops NetworkManager), `WIFI_PARAMS` (fdrv parameters),
  `WIFI_MODO=ocioso` (driver loaded, radio stopped). It removes the saved NM profile at the start and at the
  end, so as not to leave the password on the board.

## Isolating the trigger (2026-11-30, 00:22–00:52; driver 5.0, NetworkManager stopped)

| Mode (`WIFI_MODO`) | What the radio does | Result (log) |
|---|---|---|
| `ocioso` | driver loaded, `wlan0` DOWN | **stable for 600 s** (002214) |
| `up` | `wlan0` UP, no scan or connection | **stable for 600 s** (003451) |
| `scan` | `iw scan` every 10 s | **spontaneous reset** between 113 and 133 s (004709) |
| (full, round 001743) | scan + start of connection | oops from a corrupted pointer at 76 s |

- With the radio stopped or merely on, nothing happens in 10 min. **The problem starts when the radio
  operates** (scan, connection, traffic). It is one round per mode, so it is an indication, not statistics.
- The reset in the `scan` round came **with no kernel message at all**: the last heartbeat is at 113.7 s and
  then comes `HELLO! BOOT0 is starting!`. It was not a panic, which would have appeared on the serial with
  `loglevel=4`. It was a hardware reset: SoC watchdog or PMIC. The reason is not recorded in the
  BSP dmesg. systemd does not use the watchdog (`RuntimeWatchdogSec` commented out), and it was not possible to
  see whether `/dev/watchdog0` was armed.
- On the warm reset, BOOT0 could not initialize the card ("Card did not respond to voltage
  select", "Loading boot-pkg fail"). This is compatible with a card that stays at 1.8 V UHS
  because it was not powered off. The watchdog power-cycled via the outlet and everything went back to normal.
- Overall picture: memory corruption (oops with 2 bits cleared), silent freezes and a hardware
  reset, all **only with the radio operating**. Both hypotheses remain: (a) a driver bug
  in the RX/TX path (write outside the buffer, DMA) and (b) an electrical problem when the radio operates. The
  3.3 V dcdc1 line feeds "vcc-wifi-hub-pci-gpio-led" (table in finding 0006). The hardware
  reset weighs slightly in favor of (b), but nothing here separates the two.

## Possible next steps

1. **Software:** our own mainline kernel with `KASAN_GENERIC`, plus Alastair's USB series and the 5.0
   driver (which builds on 7.4). KASAN shows who writes out of bounds. Gate: port or build the driver
   out of tree.
2. **Electrical:** measure dcdc1 (3.3 V Wi-Fi/hub) with an oscilloscope during the scan, and read the
   AXP318W power-off/reset reason registers (they need the datasheet; no inventing
   addresses). Touching voltage is a gate.
3. Report to radxa-pkg/aic8800 with the oops (public, so it is a gate and stays as a draft).

## Mainline with KASAN (decision 0005; 2026-11-30, 01:10–02:25)

- Kernel `7.4.0-rc1-a733bringup-kasan+` (worktree `../wt/wifi-k`, patches in
  `patches-lab/wifi-kasan/`). The aic8800 5.0 driver **builds first try** against it, out of
  tree. The Image is 81 MB (KASAN) and U-Boot loads it without problems.
- **USB does not come up:** `dwc3-generic-plat 6a00000.usb: this is not a DesignWare USB3 DRD Core` and
  `-ENODEV`. DWC3 misreads its own ID register.
- The read-only diagnostic (`lab/testes/usb-diag.sh`, log `*-seguro-usb-diag`) showed:
  - genpd **USB2 on** and PCIE on;
  - the `bus-msi-lite0/1/2` gates **off**. On the BSP, msi-lite1/2 are on with consumers.
- Putting `CLK_BUS_MSI_LITE1/2` in the DWC3 clocks **did not fix it** (2nd round, same error).
- The PCK-600 clock checks out: the BSP uses `r-ppu`, which is mainline's `bus-r-ppu`.
- Remaining difference from the board where Alastair validated (OrangePi 4 Pro): there the
  **combophy0 is enabled in USB 3 mode** (patch 7/11, which does not apply on top of the PCIe series
  we have), with a 1.8 V SerDes regulator. Hypothesis: the A733's DWC3 depends on the SerDes or on the
  Combo PHY to respond. Not confirmed.
- Search for Alastair's tree (2026-11-30, 02:40): **not found**. Patch 7/11 expects
  `phy-sun60i-combophy.c` in blob `ed7a0d432ae2`, but the published PCIe series ships a different one, i.e.
  he used an unpublished revision. The jonas5/orangepi-4pro-armbian repository uses another
  implementation (derived from the BSP, 7.1.5) and the two cannot be combined.
- SerDes dependency test (2026-11-30, 02:50): clocks `SERDES_PHY/AHB_SERDES/MBUS_SERDES/
  HOSC_SERDES0` and reset `RST_BUS_SERDES` in the DWC3 node, enabled before the ID check
  (`dwc3_core_probe`: deassert → clocks → `dwc3_core_is_valid`). **The same error.** It is ruled
  out that the problem is just a missing SerDes clock/reset. The change was reverted.
- Remaining suspicion: Alastair's prerequisite **"A733 PCK-600 power domain fix"**, which was not
  published (it only appears as a prerequisite-patch-id). genpd shows USB2 "on" (software
  state), but the domain may not actually be powered on in hardware.

## Comparison with the BSP (2026-11-30, 03:00–03:30)

Sources: `radxa/allwinner-bsp` (`drivers/pm_domain/pck600_domains.c`, `drivers/usb/dwc3/dwc3-sunxi-plat.c`,
`phy-sunxi-plat.c`, `drivers/clk/sunxi-ng/ccu-sun60iw2.c`, `include/dt-bindings/{clock,reset}/sun60iw2-ccu.h`)
and NetBSD `sys/arch/arm/sunxi/sun60i_a733_ppu.c`.

| Item | BSP | Mainline (ours) | Same? |
|---|---|---|---|
| PCK-600: power on the domain | writes 0x8 to `id<<12 + 0x0`, waits on `+0x8` | same; an error would be logged and there was none | yes (NetBSD too) |
| PCK-600 clock | `r-ppu` | `CLK_BUS_R_PPU` | yes |
| Clocks of the `snps,dwc3` node | `USB2_MF` (bus), `USB2_U2_REF` (ref), `USB2_SUSPEND` | all 3 and more: bus-usb2, ahb-usb-sys, u3-utmi, u2-pipe, usb2-sys, msi-lite1/2, usb01-ref (test) | yes (superset) |
| DWC3 reset | `RST_USB_2` = `0x135c` bit 16 | `RST_BUS_USB2` = `0x135c` bit 16 | yes |
| Glue (`dwc3-sunxi-plat`) before the core | releases resets, enables clocks, creates the child; no registers | generic-plat does the same | yes |
| USB2 PHY probe | does not write registers (only in init) | same | yes |

Tests that did **not** change the "not a DesignWare USB3 DRD Core" error:
- msi-lite1/2 gates;
- SerDes clocks and reset;
- `usb2-u2-ref` + `usb01-ref`;
- MSI-Lite 1/2 resets. This test took the SD card down when DWC3 reasserted the resets on
  failure: those resets were already released, and MSI-Lite is shared with the mmc.

**Conclusion:** the difference is not in the clock, reset or power domain described in the DT. Either it is
a write that the BSP (or the BSP's firmware or U-Boot) does somewhere else, or Alastair has an
unpublished piece (the "PCK-600 fix" or the PCIe/Combo PHY revision). The shortest path is to
ask him.

## Root cause of "not a DesignWare" (2026-11-30, 02:55–03:35)

Method: register-only reads (`/dev/mem`, `lab/testes/usb-regs.sh`) on the BSP with USB
working, and LAB diagnostic prints in mainline's `dwc3_core_is_valid` (diff in
`patches-lab/wifi-kasan/LAB-diag-usb3p1-20261130.diff`). Kernel tested: `7.4.0-rc1-a733bringup-kasan+`
(worktree `../wt/wifi-k`, branch `wifi/kasan-usb` + the diff), always via `ENTRY=2 lab/run-seguro.sh usb-diag`.

1. **On mainline DWC3 reads all zeros** (GSNPSID, GUID, GCTL), even 210 ms later, with PD_USB2
   actually on in hardware (PWPR=PWSR=8) and the reset released. On the BSP: GSNPSID = `0x33313130`
   (DWC_usb31). Evidence: `0008-wifi-bsp/usb-regs-bsp.txt`, `usb-diag-passos-ccu.txt`.
2. **The CCU is not the cause.** At probe, the CCU's USB registers are the same as the BSP's. Turning on,
   one at a time, everything the BSP has extra (`0x5c0` b31/b29, `0x5e0`, USB PHY0/1 resets and gates,
   OTG, EHCI1/OHCI1) changes nothing (`usb-diag-passos-ccu.txt`). Contrary to what mainline
   assumes, `0x135c` bit0 (`bus-usb2`) is not writable and stays 0 on the BSP. Using only the BSP's clocks
   in the node did not fix it either (run 030155).
3. **Cause: the USB 3.1 controller's gate lives in the SerDes subsys block, outside the CCU.** The register
   is `SUBSYS_USB3P1_BGR` = `0x6c00008`, with `USB3P1_HCLK_EN` BIT(16), `USB3P1_ACLK_EN` BIT(17) and
   `USB3P1_USB2P0_PHY_RSTN` BIT(4). The source is the BSP's `drivers/phy/sunxi-cadence-combophy.c`
   (`combo_usb_clk_set()`, called in the SerDes probe). On the BSP it is `0x00030010`; on mainline,
   `0x00000000`. The mainline Combo PHY we have only handles `PCIE_BGR` (+0x4). Writing `0x00030010`
   before reading the ID, **GSNPSID reads `0x33313130`**, the same as the BSP
   (`usb-diag-usb3p1-bgr.txt`). This explains why it worked for Alastair: his patch 7/11 (the Combo PHY's
   USB3 mode) must enable this gate.
4. **Next blocker: USB3-side clocks.**
   - Mainline's `DCTL.CSFTRST` does not clear ("DWC3 controller soft reset failed").
   - The BSP 5.15 does not even use CSFTRST in host-only: it only pulses PHYSOFTRST on the PHYs. Mimicking the BSP
     (LAB), the core comes up and registers the xHCI, but the **xHCI times out on setup** (`can't setup: -110`,
     `usb-diag-xhci-timeout.txt`).
   - Did not fix it: `USB3P1_ONLY_UTMI_CLK_SEL` (b21), b21+b20 and removing `snps,dis_u3_susphy_quirk`.
   - Hypothesis: without the Combo PHY in USB3 mode, which generates the pipe clock, the xHCI does not come out of
     reset. The BSP also enables the `serdes1v8-supply` regulator (human gate).

**Possible upstream contribution:** the A733's DWC3 depends on the SerDes `USB3P1_BGR`, which no
published driver enables (the PCIe series only handles `PCIE_BGR`). This should go to Alastair or to the
series review. Sending e-mail is a gate.

## USB working on mainline (2026-11-30, 05:30–05:42; options "c" and "a" approved by the human)

- **(c) Where the xHCI hung:** in HCRST. `USBCMD` stays at `0x2` and the reset never completes
  (`usb-diag-xhci-hcrst.txt`). The block was missing a clock.
- **(a) Combo PHY in USB3 mode:**
  - Driver: `sunxi-cadence-combophy.c` + `combo0_calib_array.h`, from patch 0050 of Armbian PR
    10712 (Alastair D'Silva, derived from the BSP), built as `CONFIG_PHY_SUNXI_CADENCE_COMBOPHY_LAB=y`.
  - DT: node `serdes@6c00000` as in the Armbian DTS (0054), with the RTC's dcxo-serdes clocks
    and `serdes1v8-supply = <&reg_cldo5>` (fixed 1800 mV, same as the BSP). The mainline syscon was
    turned off. DWC3 with `phys = <&u2phy>, <&combo0_usb>`.
  - Kernel LAB diff: `patches-lab/wifi-kasan/LAB-diag-usb3p1-20261130.diff`. The two new files
    come from 0050 and are not in the diff.
  - The PHY comes up (1192 "golden" registers applied, PMA ready) and cldo5 stays at 1800 mV, but
    HCRST still hangs (`usb-diag-combophy-armbian.txt`). The Armbian driver writes
    `USB3P1_BGR = 0x00330033`.
- **With `USB3P1_BGR = 0x00030010`, the exact BSP value, written before the soft reset, USB
  works:**
  - HCRST completes in ~200 ms;
  - the xHCI registers the USB 2.0 and USB 3.x buses (hci 0x120, same `hcc params` as the BSP);
  - the board's hub is enumerated: `1-1 1a40:0101 USB 2.0 Hub speed=480` (`usb-diag-xhci-ok.txt`).
  - One of bits 0/1/5/20/21 that the Armbian driver enables gets in the way. Without the USB3 PHY, bits
    20/21 alone were not enough.
- Still LAB (only the BSP's host-only soft reset and the `USB3P1_BGR` value) and they need to become
  real patches.
- **The Wi-Fi chip (a69c:8d80) still does not show up behind the hub.** On the BSP, it is powered by two
  always-on `regulator-fixed`, with R-PIO GPIOs (`pinctrl@7025000`, bank 1):
  - `wifi_power_en` on PM0;
  - `wifi_chip_en` on PM1.

  The A7A's mainline DTS has neither. Adding them is a regulator in the DT: human gate.

### Confirmation of the Wi-Fi power pins (2026-11-30, 05:55, read-only)
`lab/testes/gpio-wifi.sh` (`/sys/kernel/debug/gpio`, pinmux and regulators) on both kernels:
- **BSP:** `gpio-384 (PM0) wifi_power_en out hi` and `gpio-385 (PM1) wifi_chip_en out hi`, both 3300 mV,
  with no other owner. `PL2 usb0-vbus` and `PM5 usb1-vbus` are also output high.
  Evidence: `0008-wifi-bsp/gpio-wifi-5.15.1.txt`.
- **Mainline:** none of these pins is requested, so they stay in the reset state. No DT node
  uses PM0/PM1. Evidence: `0008-wifi-bsp/gpio-wifi-7.4.0.txt`.

### Confirmation from the Radxa schematic (2026-11-30)
Source: `radxa_cubie_a7a_v1.10_schematic.pdf`
(https://dl.radxa.com/cubie/a7a/docs/hw/radxa_cubie_a7a_v1.10_schematic.pdf, rev. V1.10 of 2025-04-28;
it remains to be confirmed that our board is this revision).

- **Page 7 (SoC):** `PM0` → net `USB_WIFI_PWR`; `PM1` → net `WL-REG-ON`.
- **Page 13 (WIFI/BT):**
  - Module **FCU760K** (U3, which contains the AIC8800D80). Its USB goes on `USB4_DP/DM`, port 4 of the
    hub, which confirms the `1-1.4` seen on the BSP.
  - `WL-REG-ON` → R20 0 Ω → `WL-REG-EN` = pin 17 **CHIP_EN** of the module.
  - `USB_WIFI_PWR` → R41 10 kΩ → base of Q9 (NPN MMBT3904). Q9 pulls down the gate of Q8 (P-MOS WPM2015,
    with R33 10 kΩ pull-up to `VCC-WIFI`) and Q8 switches `VCC-WIFI` → `WIFI_3V3` (the module's VBAT).
    **High level turns the power on.** With the pin as an input, as on mainline, Q9 is cut off and the
    module has no power.
- This confirms the BSP polarity (`enable-active-high`, output high) and explains why Wi-Fi does not
  show up on mainline.

### Wi-Fi powered on mainline (2026-11-30, 06:07)
- The human confirmed the board revision from a photo: the silkscreen says **"Cubie A7A V1.10"**, the same as the
  schematic. He also authorized the regulator gate.
- Two `regulator-fixed` entries went into the LAB DTS, always-on and active high:
  - `wifi-power-en` on PM0 (`<&r_pio 1 0>`);
  - `wifi-chip-en` on PM1 (`<&r_pio 1 1>`);
  - input from the 3.3 V dcdc1, with 1 ms startup, as on the BSP.
- Result: `usb 1-1.4: New USB device found, idVendor=a69c, idProduct=8d80`, "AIC Wlan", 480 Mbit/s
  (`0008-wifi-bsp/usb-diag-wifi-energizado.txt`). The test kernel now has USB and Wi-Fi visible,
  ready for the aic8800 5.0 driver with KASAN (decision 0005).

### Board USB map from the schematic (2026-11-30, read-only)
Human's question: is Wi-Fi limited to 480 Mb/s even though it is on a USB3 controller?
Source: the same V1.10 schematic. Pages 3 (BLOCK), 6 (A733 Analog&High-speed) and 14 (USB20_USB30).

- **USB 3.1 controller (DWC3, `phys = <&u2phy>, <&combo0_usb>`):**
  - **SuperSpeed pair:** leaves via the SoC's `COMB0-TX0/TX1` pins (page 6), nets `USB_SSTX0P/N` and
    `USB_SSRX0P/N`. It goes **only** to the **bottom** port of the stacked connector `CON1`
    (`USB3_TYPE_A_BOTTOM`, RX/TX pins, page 14). Nothing else uses the USB3 path.
  - **High-Speed pair** (`USB2-DP/DM`): goes to the **FE1.1s hub** (U6, page 14; `1a40:0101` in the log). Hub
    ports:
    - port 1: **top** port of `CON1` (`USB1_DM/DP`);
    - ports 2 and 3: dual connector `J4` (`USB2_*`, `USB3_*`);
    - port 4: FCU760K Wi-Fi/BT module (`USB4_DP/DM`, page 13; the log's `1-1.4`).
- **Bottom port of `CON1`:** its USB 2.0 wires (`USB1-DM/DP`, page 6) come from the SoC's USB1 port
  (EHCI/OHCI), not from DWC3. So:
  - a USB3 device plugged in there uses DWC3, via the SuperSpeed pair;
  - a USB 2.0 device plugged in there uses EHCI and does not go through the hub.
  The block diagram (page 3) matches this: "USB1(HOST)/USB0(OTG)" next to the "PCIe3.0&USB3.1" combo
  goes to the "USB3.0" port, and "USB2" goes to the "USB HUB", which feeds the USB 2.0 ports and the
  "WIFI&BT" (`USB_HUB4`).
- **The other combo** (`PCIE1-*/USB2-U3-*`, COMB1, page 6) goes to PCIe (page 16, NVMe).
- **Consequence for Wi-Fi:** the **480 Mb/s** ceiling comes from the board design, and software does not change
  that. The bandwidth is **shared** between Wi-Fi and the hub's 3 USB 2.0 ports. This explains the log
  `usb-diag-wifi-energizado.txt`: `usb2` (10000 Mb/s) appears empty because there was nothing in the bottom
  port, and Wi-Fi appears at `1-1.4` at 480.
- Still to confirm on the board: the Wi-Fi's `bcdUSB` field (`lsusb -v -d a69c:8d80`) and a USB3 flash drive in the
  bottom port enumerating at SuperSpeed (Lab role).

## Memory corruption × amount of RAM (mainline KASAN, 2026-11-30, 06:14–08:10)

Kernel `7.4.0-rc1-a733bringup-kasan+` (#10; #11 = #10 + 32-bit DMA hack), aic8800 5.0 driver
built out of tree against `../wt/build-wifi` (`fdrv` needs
`KBUILD_EXTRA_SYMBOLS=<aic_load_fw>/Module.symvers`) and installed in `updates/` by `deploy.sh`.
udev loads the driver by itself at boot. The entries `teste-mem3g`, `teste-mem1g` and `teste-mem2g`
(4, 5 and 6) were created with `lab/prep-mem-entry.sh`. RAM starts at 0x4000_0000.

| Log (`logs/…-seguro-wifi-bsp`) | RAM | USB DMA | Test | Result |
|---|---|---|---|---|
| 20261130-061408 | 8 GB | 64-bit | scan | ❌ oops at ~16 s (stack depot, `folio_batch_move_lru`), hung |
| 20261130-062606 | 3 GB | 64-bit | scan | stopped early (script bug); 0 oops in ~45 s |
| 20261130-063710 | 3 GB | 64-bit | scan 300 s | ✅ 26 scans, 0 oops |
| 20261130-065401 | 3 GB | 64-bit | full | ❌ oops in `udevadm` (kernfs/strcmp) **before** the driver ("Not tainted"); boot did not reach login |
| (no DHCP) | 1 GB | 64-bit | full | associated (WPA, 5.7 GHz HE80); no DHCP client outside NM; 0 oops |
| 20261130-071935 | 1 GB | 64-bit | full + NM | ✅ connection, download 24 Mbit/s, 300 s of load, 0 oops |
| 20261130-073154 | 2 GB | 64-bit | full + NM | ✅ connection, download 77 Mbit/s, 300 s of load, 0 oops |
| 20261130-074415 | 8 GB | **32-bit** (`lab,dma-32bit`) | full + NM | ❌ KASAN at 39 s |

- iperf gave 0 in all of them: the VM's iperf3 server (10.1.50.102) did not answer over the Wi-Fi
  network (10.1.91.0/24). Not investigated.
- **KASAN report with 8 GB and 32-bit DMA:** `use-after-free in rb_find_bss` (cfg80211), read
  by thread `aicwf_msg_busrx` in `rwnx_rx_scanu_result_ind` → `cfg80211_inform_bss_data`. The
  report **does not add up**: the page is slab, but the shadow of the whole neighborhood is `ff` (free
  page) and the "Allocated by" stack came out empty. Most likely it is corruption of the memory (or of the
  shadow), not a classic use-after-free. The object was at phys 0x1_00E6_5268.
- **What this rules out:** (1) bit 31 (the human's suggestion): with 2 GB the RAM goes up to 0xBFFF_FFFF and
  it passed; (2) USB DMA above 4 GB only: limiting DWC3/xHCI to 32 bits (dwc3 core +
  `XHCI_NO_64BIT_SUPPORT`, diff in `patches-lab/wifi-kasan/LAB-dma32-20261130.diff`) did not fix it.
- **What remains:** the failure depends on **how much RAM** the kernel uses (≤2 GB passes, ≥3 GB fails) and
  not on the USB DMA mask. Hypotheses: (a) unstable DRAM in the upper part (another rank/chip),
  getting worse with the radio's electrical load (matches the hardware reset seen on the BSP); (b) another
  DMA master or the upper region itself badly configured by boot0/U-Boot. One round per
  configuration: repeating is still needed.
- Suggested next test: `memtest=` at boot (CONFIG_MEMTEST) with 8 GB, without Wi-Fi, and
  `memtester` with the radio active × stopped; and repeat 2 GB and 3 GB to get statistics.

## DRAM, BSP with 2 GB and serial TX (2026-11-30, 09:40–11:45)

- **memtester on the BSP with 8 GB, without Wi-Fi** (`lab/testes/memtester.sh`, 8 processes × 899 MB):
  - `logs/20261130-110538-seguro-memtester`: fast tests (mask `0x180FF`), 3 passes,
    **PASS**, 0 failures;
  - before that, 28 min of only the slow tests 8–14 (mask `0x7F00`, which by mistake selected
    those), 0 failures on the serial. In memtester 4.5 `MEMTESTER_TEST_MASK` lists the tests that
    **run**.
  - Conclusion: the DRAM is fine with the radio stopped.
- **BSP with `mem=2G`** (entry 7 `wifi-mem2g`): `logs/20261130-112544-seguro-wifi-bsp`, oops in the
  scheduler (`rt_mutex_setprio`, panic) at 32 s, right after `insmod aic8800_fdrv`. `mem=2G`
  was confirmed (`logs/*-seguro-meminfo`: `40000000-bfffffff : System RAM`, 1966 MB).
  **The rule "≤2 GB stays stable" does not hold for the BSP**; the mainline passes with 1 and 2 GB (one
  round each) may have been luck.
- **Mainline with 8 GB and serial TX in break (0 V)** during the whole test
  (`lab/run-sem-tx.sh` + `console.py escuta`; the test runs over SSH and RX records the serial):
  `logs/20261130-113808-semtx-wifi-bsp`, KASAN `slab-out-of-bounds in fpsimd_save_user_state` (NetworkManager)
  at 39 s, then panic. **TX at 3.3 V on the rail is not the cause.** GND is still shared.
  The aic `.ko` files on mainline stay in `/root/a733-testes/ko-<version>`, outside autoload.
- **Common point of all the failures:** they start seconds after `aic8800_fdrv` comes up and the radio
  starts receiving (NM scan), on any kernel, with any amount of RAM on the BSP and with
  TX at 0 V. KASAN never catches the writer, which is typical of a DMA write (KASAN does not
  see DMA) or of an electrical fault.
- Checked in the 5.0 driver source (`aicwf_usb.c`): the RX URBs use the same size as the allocated
  skb (2048 or 20480 with aggregation), so there is no obvious overflow on reception. The A733 DT does not
  mark anything as `dma-coherent`.
- **Hypotheses that remain:** (a) a firmware/driver bug that makes the chip send more data than
  agreed, or a bug in the A733's USB controller with the FE1.1s hub; (b) a voltage drop in the overall
  supply (5 V power supply or dcdc1) when the radio transmits.
- **Tests that depend on physical access:** another power supply; measuring 5 V and 3.3 V
  (dcdc1) during the scan; a USB Wi-Fi adapter from another vendor on the top port (`CON1`,
  same hub) to see whether the corruption follows the aic8800 or the USB path.

## usbmon during the failure (2026-11-30, 11:44; `logs/20261130-114430-semtx-wifi-bsp`)

`ENTRY=2 USBMON=1 lab/run-sem-tx.sh wifi-bsp` (mainline 8 GB; the capture of bus 1 goes over
SSH to `usbmon.txt` on the VM, 2663 lines, and survived the panic). KASAN reported
`slab-use-after-free in __mutex_lock` and there were several "Unable to handle", right after `fdrv`.

- **Device 8d81 (the driver's):** 0 transfers with errors. Messages (EP2 IN, 2048-byte URBs): all with
  status 0, largest received = **556 bytes**. Data (EP1 IN, 20 URBs of
  20480): **none completed** until the failure, so there was no data traffic.
- The only errors are 20 × `-71` (EPROTO) on EP2 IN of device 8d80, on disconnect to
  re-enumerate as 8d81. This is expected.
- **Conclusion:** USB delivered only small, correct messages. There is no DMA buffer overflow
  nor transfer error. The corruption comes from the **software** that processes these messages (the
  `aic8800_fdrv` driver), in a pattern that KASAN does not catch: a write through a stale pointer to an object already
  **freed and reallocated** to another owner (KASAN only sees it while the object is in quarantine).
  The victims vary on each round (stack depot, `task_struct`, folio, `cfg80211_bss`, mutex).
- Side bug found in `aic_load_fw` (`aicwf_txq_prealloc.c`): `aicwf_prealloc_txq_free()` does not
  zero `prealloced`, so a second load of `fdrv` receives `NULL`. It is not the cause here.
- Next: audit `fdrv`'s message path (`usb_msg_busrx_thread` →
  `aicwf_process_msg_rxframes` → `rwnx_rx_handle_msg` → `cmd_mgr_msgind`), especially who frees
  skbs and `rwnx_cmd`, and test with a larger KASAN quarantine (`kasan.quarantine_size`? it does not exist
  in GENERIC; alternative: `slub_debug=FZP` with poison, which catches writes to a free object on
  reallocation).

## Bits that fall from 1 to 0 (2026-11-30, 12:12; `logs/20261130-121155-semtx-wifi-bsp`)

Mainline 8 GB with `slub_debug=FZPU` (entry 8 `teste-slubdebug`, created with
`lab/prep-mem-entry.sh slub_debug=FZPU`). This time the scan did manage to list 33 networks, but:

- before the panic, a `list_del corruption` WARNING in the free page list, freeing a
  skb in `aicwf_process_msg_rxframes`:
  `prev->next should be fffffdffc3354a08, but was fffffdffc3314a08`.
  The two values differ by **a single bit** (bit 18, from 1 to 0);
- then, a panic in the stack depot (`find_stack`) with address `fffb0000e2427cd0`, which is a
  linear-map pointer (`ffff0000…`) with **bit 50 from 1 to 0**.

Reviewing the earlier rounds with the same eye:
- `fffe0000c940d260` and `fffe0000c0003048` (8 GB rounds): `ffff0000…` with **bit 48 from 1 to 0**;
- on the BSP, the oops with "function pointer with 2 bits cleared" (driver 5.0 section, above).

A software bug (use after free, overflow) writes whole values, it does not erase isolated
bits. **Bits that fall from 1 to 0 only while the radio operates** point to a hardware error in
the memory: DRAM losing charge, power supply (VDD2L/eldo1 at 1.075 V set by boot0, dcdc1, 5 V supply)
or radio interference. This explains why KASAN never finds the writer, why memtester passes with the
radio stopped, the failure on both kernels and the hardware reset seen on the BSP.
Next: memtester **with the radio doing scans** (`lab/testes/wifi-memtester.sh`) × without radio, on the
same entry.

## Proof: the DRAM loses bits on lines DQ16/DQ18 with the radio active (2026-11-30, 12:15–12:25)

Same entry (6, mainline `mem=2G`), same kernel and the same memtester (4 × 169 MB, 3 passes,
fast tests `0x180FF`). In both cases aic8800 stays outside autoload.

| Log | Radio | memtester failures | Flipped bits (XOR) |
|---|---|---|---|
| `20261130-121459-semtx-wifi-memtester` | continuous scans (`lab/testes/wifi-memtester.sh`) | **48** (+0 oops) | 33 × bit 18, 12 × bit 16, 1 × 16+18; 2 × "bad address line" |
| `20261130-121955-semtx-memtester` | off (driver not loaded) | **0** | — |

- In the 64-bit words, the failures fall **only on bits 16 and 18**. The kernel corruptions fell
  on bits 18, 48 and 50. In 32-bit transfers, bits 48/50 go through the same lines as
  16/18. So they are **two DRAM data lines, DQ16 and DQ18 (byte 2), that lose bits when
  the radio operates**.
  - This is an inference from the bit positions: the bus width and the line order
    on the A733 were not checked in the manual or in the schematic.
- Conclusion: **the problem is hardware.** It is not the aic8800 driver nor the mainline kernel. It explains
  all the observations:
  - KASAN with no writer;
  - both kernels failing;
  - memtester clean without radio;
  - the hardware reset seen on the BSP.
- Candidates (to investigate, without inventing values):
  1. DRAM margin on byte 2 (boot0 training/ODT/drive, or the VDD2L voltage, which boot0
     sets at 1.075 V on eldo1, versus 0.9 V in the schematic);
  2. supply noise when the radio operates (dcdc1, 5 V supply);
  3. RF coupling from the Wi-Fi module into the DRAM traces.
- Tests that touch voltage, boot0 or hardware are a human gate. Reporting to Radxa is public (gate).
## The trigger is transmission; eldo1 at 0.9 V does not fix it (2026-11-30, 12:55–14:00)

Mainline `mem=2G` (entry 6), memtester 4 × ~170 MB × 3 passes (`lab/testes/wifi-memtester.sh`)
together with the radio in different modes, with NetworkManager stopped (`WIFI_SEM_NM=1`), except in the 1st
battery.

| Log (`logs/…-semtx-wifi-memtester`) | Radio | TX? | Result |
|---|---|---|---|
| 20261130-133201 (A2) | interface up, no scan | no | ✅ 0 failures, 0 oops |
| 20261130-133651 (B2) | 41 **passive** scans | no | ✅ 0 failures, 0 oops |
| 20261130-134139 (C2) | 13 active scans (1 dBm request **ignored**: 18 dBm) | yes | ❌ 3 failures (bit 18) |
| 20261130-134627 (D2) | active scans, 18 dBm | yes | ❌ board hung at ~80 s |
| 20261130-135004 | active scans, 18 dBm, **eldo1 = 900000 µV** (entry 9 `teste-eldo09`, decision 0006) | yes | ❌ 28 failures (all bit 18) |

Rounds with NetworkManager on, which does active scans by itself: `20261130-125504` ("up" mode)
gave 1 failure on bit 18 and 2 oops; `20261130-125945` (passive) had corruption in the kernel. On the other hand
`20261130-132643` (active, NM on) gave 0 failures. One clean round of each mode and the large variation
between identical rounds call for repetition before quantifying.

- **The trigger is the radio transmitting** (probe requests of the active scan, connection traffic).
  Receiving, changing channel and listening do not cause failures.
- The driver accepts `iw set txpower fixed` (rc=0), but stays at 18 dBm: the power cannot be
  lowered by software with `iw`.
- **VDD2L at 0.9 V (the schematic's value) does not fix it.** The eldo1 voltage is not the cause. The normal DTB
  still has 1.075 V (decision 0004); the 0.9 V one lives only in `/boot/teste/eldo09.dtb`.
- What remains:
  1. supply drop or noise at the TX peak (5 V supply, 3.3 V dcdc1, or the DRAM rail
     that feeds byte 2);
  2. RF coupling from the module/antenna into the DRAM byte 2 traces;
  3. byte 2 margin in boot0's training (ODT/drive/vref).
- All of them require physical access or touching boot0 (gate). Useful tests for the human:
  - another 5 V supply (a sturdier one);
  - antenna moved away or disconnected;
  - oscilloscope on 5 V and dcdc1 during the active scan;
  - another Cubie A7A unit, to know whether it is the board or the design.

## Antenna and serial adapter (2026-11-30, 15:10–16:00)

Same test in the rounds below: `wifi-memtester`, active scans, NM stopped, mainline `mem=2G`,
4 × ~170 MB × 3 passes, 13 scans.

| Log (`logs/…`) | Antenna | TTL adapter | Result |
|---|---|---|---|
| (5 rounds from 12:14–14:00, tables above) | original position | connected | 4 of 5 failed: 48, 3, 28 failures and 1 hang |
| `20261130-151453-semtx-wifi-memtester` | **moved** by the human | connected | ✅ 0 failures, 0 oops |
| `20261130-151950-semtx-wifi-memtester` | moved | connected | ✅ 0 failures, 0 oops |
| `20261130-152441-semtx-wifi-memtester` | moved | connected | ✅ 0 failures, 0 oops |
| `20261130-154950-semserial-wifi-memtester` | back, **near** the original (not exact) | **disconnected** (pins and USB) | 1 failure ("possible bad address line"), 0 data bits, 0 oops |
| `20261130-155445-semserial-wifi-memtester` | same | disconnected | ✅ 0 failures, 0 oops |

- **The antenna position changes the result**: with the antenna moved, 3 of 3 rounds clean. This
  reinforces the **RF coupling** of the transmission into the DRAM's DQ16/DQ18 lines.
- **Without the TTL adapter**, with the antenna near the original position, the failures nearly vanished (1 address
  failure, 0 data bits in 2 rounds, against 4 of 5 bad rounds with the adapter). It is
  plausible that the adapter's wires, attached to the board's connector, picked up the RF and carried it into
  the board. This is not proven: the antenna did not return exactly to the original place. The test that
  separates the two effects: antenna fixed in its current place and the adapter reconnected; if the failures come back
  strongly, the adapter is the path.
- New tool: `lab/run-sem-serial.sh` (`ENTRY_LABEL=<label>`). It switches extlinux's `default`,
  power-cycles via the outlet, runs the test over SSH and sets `default` back to `seguro`. It worked in both
  rounds.

Photo of the lab antenna position, taken by the human on 2026-12-08 (the position used by the
lab runs since this round): `docs/fontes-fotos/antena-1.jpg`, `docs/fontes-fotos/antena-2.jpg`.
The flexible adhesive antenna hangs on its cable off the board edge, past the USB-C power
connector, and is not stuck to the board.

## Full Wi-Fi with 8 GB, without the adapter and with the antenna moved (2026-11-30, 16:03–16:20)

`ENTRY_LABEL=teste lab/run-sem-serial.sh wifi-bsp 1800` (mainline KASAN, 8 GB, NM on,
`WIFI_SOAK=600`). Log: `logs/20261130-160309-semserial-wifi-bsp`.

- Firmware, `wlan0`, scan and WPA connection at 5 GHz HE80 (`casa`): all PASS, IP 10.1.91.115 via DHCP.
- Internet download: 81 Mbit/s (with KASAN). Link rates at the end: RX 360.3 Mbit/s
  (HE-MCS 7), TX 432.4 Mbit/s (HE-MCS 8).
- **10 min of continuous load: PASS, 0 oops.** Before (antenna in the original position, adapter connected),
  this configuration hung or corrupted within seconds.
- iperf did not run: the runners' wait process used `grep --line-buffered`, which the VM's BusyBox
  does not have, and it died immediately. This also affected the earlier rounds. Fixed in commit
  00b6e7d (`tail -F | while read`), together with the new `lab/checa.sh`.
- Only one round: repeating and measuring iperf is still needed.

## iperf and load repetitions (2026-11-30, 16:18–17:00)

iperf is the server on the board and the client on the VM (the firewall only allows 10.1.50.0/24 → 10.1.91.0/24).
It needs **source routing** on the board: without it, the board answers the VM directly via `eth0`
(10.1.50.0/24), the firewall sees only half of the connection and drops it (`logs/20261130-161819-…`: the
server listened for 80 s and no connection arrived). Fixed in `lab/testes/wifi-bsp.sh`
(`ip rule from $IP lookup 91`), commit bd35aa3.

Mainline KASAN, 8 GB, without the TTL adapter, antenna moved, NM on,
`ENTRY_LABEL=teste lab/run-sem-serial.sh wifi-bsp`:

| Log (`logs/…-semserial-wifi-bsp`) | Load | Internet download | iperf board RX / TX (Mbit/s) | oops |
|---|---|---|---|---|
| 20261130-160309 | 600 s ✅ | 81 | — (runner bug) | 0 |
| 20261130-162428 | 30 s ✅ | 74 | 155 / 195 | 0 |
| 20261130-162925 | 600 s ✅ | 56 | 151 / 184 | 0 |
| 20261130-164324 | 600 s ✅ | 53 | 72 / 185 | 0 |

- **4 of 4 rounds stable with 8 GB** (30 min of load in total), against the failure within seconds
  before (antenna in the original position, adapter connected).
- The throughputs are with KASAN, which weighs heavily: they are not valid as a performance measurement. The physical ceiling is
  the hub's USB 2.0 (480 Mbit/s, shared). The RX drop to 72 in the last round was not
  investigated (home network, a single measurement).
- Still needed to close the diagnosis: separate the antenna from the adapter (reconnect the TTL with the antenna
  fixed) and measure on a kernel without KASAN.

## The TTL adapter is not the cause; the exact antenna position is (2026-11-30, 17:38–17:53)

The human reconnected the TTL adapter (pins and USB) without touching the antenna (which stays "near the
original", since 15:49). Same test (`wifi-memtester`, active scans, `mem=2G`, entry 6,
`lab/run-sem-tx.sh`):

| Log (`logs/…-semtx-wifi-memtester`) | Result |
|---|---|
| 20261130-173839 | ✅ 0 failures, 0 oops |
| 20261130-174327 | ✅ 0 failures, 0 oops |
| 20261130-174815 | ✅ 0 failures, 0 oops |

Summary of all rounds with active scan:

| Antenna | TTL | Rounds | With failure |
|---|---|---|---|
| original position | connected | 5 | 4 (48, 3 and 28 failures; 1 hang) |
| moved | connected | 3 | 0 |
| near the original | disconnected | 2 | 1 (only 1 address failure, 0 data bits) |
| near the original | connected | 3 | 0 |
| near the original, full Wi-Fi with 8 GB | disconnected | 4 | 0 |

- **The TTL does not change the result.** The hypothesis that the wires pick up the RF is not confirmed.
- **The exact antenna position decides**: in the original position, it fails almost always; a small
  displacement is enough to stay clean. This is consistent with near-field RF coupling
  between the antenna and the traces or components of DRAM byte 2 (DQ16/DQ18).
- For the report: describe (with a photo) the antenna's original position and the current one. That is up to the human.
- Practical recommendation: fix the antenna away from the DRAM and SoC region (or use an
  external antenna with a longer cable, outside the enclosure).
