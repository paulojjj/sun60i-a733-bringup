# Known limitations: Debian 13 (trixie) on the Radxa Cubie A7A

**Status: draft** (issue #57, DOD-DOC-02). Not yet reviewed by the manager. Every item cites the
record it comes from; nothing here goes beyond what those records say. Open points are marked
`TODO (#N)`.

Scope: the trixie release kernel built with `PROFILE=release scripts/build.sh` (profile `release`,
PR #77, `profiles/release/README.md`). Checked against the release kernel `7.4.0-rc6-a733bringup-r6+`;
the `trixie-rc1` tag is r10. Since 2026-12-14 `main` builds r13 (base sunxi/for-next c9700803, decision
0023; USB 2.0 host from Alastair D'Silva's v3, finding 0029): the items below still hold on r13 unless
marked otherwise.

## Does not work

| Item | State | Source |
|---|---|---|
| PCIe / NVMe | Off: `CONFIG_PCIE_SUNXI` is disabled because the PCIe driver does not build on this base. Waived for the first release (D2), stays a project goal (M5). No NVMe adapter in the lab yet. | #62, decision 0012, finding 0011, `profiles/release/README.md` |
| Fan | No fan control: the fan header (`S_PWM0_7_FAN`) needs an A733 PWM driver; the upstream candidate (sun20i/sun8i PWM, v13) is not merged. | #111, findings 0009, 0010 |
| RTC across power loss | No RTC battery is fitted on the lab board (the 2-pin `RTC` connector is empty, no coin-cell holder); the clock is set by NTP (`systemd-timesyncd`), and at boot the kernel logs `rtc-hym8563 ...: hctosys: unable to read the hardware clock`. The external HYM8563 is `rtc0` (#106), so with a battery on the `RTC` connector the kernel restores the time at boot and saves NTP time to it every 11 minutes (not tested: no battery). Behaviour without network: TODO (DOD-RTC-01). | decision 0012, `docs/definicao-de-pronto.md` (RTC-01), `docs/fontes-fotos/frente.jpg` |

## Works, with care

| Item | What to know | Source |
|---|---|---|
| CPU frequency scaling | **LAB-only** CPU PLL driver and OPP tables (A55 up to 1794 MHz, A76 up to 2002 MHz) with **this board's** BSP voltages (eFuse speed bin); another board may need other voltages. Thermal control as in the BSP (power_allocator, trips 70/90 °C): under 120 s of load on all 8 cores the clusters throttle to about 1.4-1.5 GHz and stay at most 86 °C. Speed vs the BSP kernel (md5 of 1 GiB, top OPP): A55 0.96x, A76 0.76x the BSP time. | decision 0016, finding 0016, #89, `logs/20261207-202842-cd55a3940952`, `logs/20261208-024100-04667ef60d33` |
| Wi-Fi and Bluetooth (AIC8800D80, USB) | The driver is **out of tree** (`patches-lab/aic8800/`). Every kernel build ships its own prebuilt `aic8800-usb-modules-<krel>` package, installed with the kernel (no DKMS; decision 0018). Bluetooth: controller, power and scan work; **pairing is not tested** (decision 0018). | finding 0008, #61, #103, decision 0018, `docs/user-guide.md` §5, §8 |
| Wi-Fi and DRAM: antenna placement | With the radio transmitting, the DRAM lost bits on lines DQ16/DQ18 (byte 2) with the antenna in its original position; a small displacement was enough to stay clean (near-field RF coupling, hardware, not the driver nor the kernel). Recommendation: fix the antenna away from the DRAM and SoC region, or use an external antenna with a longer cable outside the enclosure. Photo of the lab position (2026-12-08): the flexible antenna hangs on its cable off the board edge, past the USB-C power connector, not stuck to the board ([photo 1](fontes-fotos/antena-1.jpg), [photo 2](fontes-fotos/antena-2.jpg)). | finding 0008 ("Antenna and serial adapter", "The TTL adapter is not the cause; the exact antenna position is") |
| Wi-Fi country | The driver starts with permissive self-managed rules (country `00`). The country is a per-installation choice through the `country_code` module parameter, not a driver default (human decision). How to set it: `docs/user-guide.md`, "Wi-Fi". | finding 0012 ("Log fixes applied and re-validated"), DOD-WIFI-04 |
| Ethernet, bidirectional load | With every eth0 interrupt on CPU0, `iperf3 --bidir` RX dropped to 500-750 Mbit/s. The image moves the eth0 RX/TX interrupts to the A76 cores (NetworkManager dispatcher): 600 s bidir TX 915 / RX 928 Mbit/s (BSP 931/933). Not yet re-run on the release kernel (DOD-ETH-03). | #60, finding 0015, `lab/prep-trixie.sh` |
| USB J4 port | An A-DATA SD600Q USB 3 SSD failed to enumerate on hub port 2 (J4) with both the BSP and mainline; the port itself works with a flash drive. Treated as a contact/cable fault of that SSD, not a kernel issue. | findings 0009, 0012 |
| USB 3 | Only the USB 3 port can run at USB 3 speed (xHCI SuperSpeed root; its USB 2 lines go to the EHCI). The other three USB-A ports and the Wi-Fi module sit behind an on-board USB 2.0-only hub (`1a40:0101`), so USB 3 disks there run at 480 Mbit/s (~38 MB/s read). SuperSpeed throughput on the USB 3 port is not measured yet. | #115, `logs/20261208-020908-04667ef60d33` |
| Ethernet MAC address | No MAC comes from the DT or the boot loader, so the driver draws a random one at every boot; systemd-udev then sets a stable MAC derived from `/etc/machine-id`. The release image ships without a machine-id (made on the first boot), so the MAC changes only if the root is re-created. Do not clone a booted card to another board: both would get the same MAC. | #59, `logs/20261208-023547-04667ef60d33`, `logs/20261208-023720-04667ef60d33` |
| USB host timeout at boot (intermittent) | **Fixed since r8/r10** by the LAB-only U2P0 PHY reset order (profiles 0040/0041): xhci host reset 0.2 ms on every checked boot. Before (r7): on 1 of 129 boots the xHCI did not start (`can't setup: -110`), so the on-board USB 2 hub, Wi-Fi/Bluetooth and the USB-A ports were missing for that boot. | finding 0021, #155, `logs/20261208-172842-2039efc198a2` |
| Wi-Fi throughput on r7 | iperf3 to the lab VM on r7: RX 161 / TX 276 Mbit/s, against the mainline baseline RX 267 / TX 302 Mbit/s (phase 4). RX is clearly lower; the cause is not known yet. | `logs/20261208-151230-seguro-wifi-bsp` (`teste-wifi-bsp.txt`), finding 0011 (`0011-phase4/e1-wifi-soak/teste-wifi-bsp.txt`) |
| Warm reboot (`reboot`) | 38/38 warm reboots on r7 reached BOOT0; the CPU frequency at reboot time (1794/2002 MHz or 416 MHz) makes no difference. With several USB disks attached, U-Boot's USB scan can delay the boot menu (`EHCI timed out on TD`); the A-DATA USB 3 SSD showed UAS I/O errors (`uas_eh_abort_handler`, `I/O error`) on the USB 3 port. Neither is a reboot failure. | finding 0019, `logs/20261208-183421-reboot-reboot`, `logs/20261209-074729-reboot-reboot`, `logs/20261209-075423-reboot-reboot` |
| Power-on after Linux has run | With the serial adapter connected, cutting the power after Linux has run leaves the board silent on the next start (no `HELLO! BOOT0`): 0/9 starts on 2026-11-29 (PD 65 W and USB-A 5 V alike; the power supply does not matter). Cutting power at the U-Boot prompt never fails. Probable cause: phantom power through the adapter's TX line (idle at 3.3 V) into the board's RX pin, so part of the board never powers down; the exact domain was not measured. Workaround: hold TX low (break) during the cut, 5/5 (and 3/3 in a later run); the lab does it in `lab/console.py` `power_cycle()`. It was only measured with the adapter attached; whether it also happens without one was not tested. | #10, finding 0003 |

## LAB-only changes in the release kernel (DOD-KERN-02)

These ship in the release kernel but are not meant for upstream in their current form. List copied
from `profiles/release/README.md` (PR #77).

| LAB-only change | Why it is needed | Record |
|---|---|---|
| eldo1 (LPDDR5 VDD2L) pinned at 1.075 V (`patches/0006`) | The factory value: boot0 programs 1.075 V and the BSP keeps it. The schematic and the upstream DTS say 0.9 V nominal; 0.9 V passed short lab tests but the release keeps factory voltages only (DOD-SAFE-01). | decision 0019, finding 0006, #64 |
| Armbian Cadence combo PHY driver + `serdes@6c00000` (cldo5) | USB 3.0 pipe clock; without it the xHCI times out | findings 0008, 0011; decision 0015 |
| `dwc3.lab_bgr` (`USB3P1_BGR = 0x00030010`) | without it the xHCI HCRST times out (-110) | findings 0008, 0011; decision 0015 |
| `dwc3.lab_softrst` (host-only soft reset as in the BSP) | the DCTL soft reset does not clear | findings 0008, 0011; decision 0015 |
| DWC3 in host mode | the USB hub and the Wi-Fi module sit behind it | finding 0011 |
| PM0/PM1 Wi-Fi enables (`regulator-fixed`) | AIC8800 power and chip enable | decision 0007 |
| serdes label glue (profile 0019) | two upstream series name the node differently | finding 0011 |
| combo PHY `dev_err_probe()` (profile 0033) | quiets the probe-deferral error | finding 0012, decision 0011 |
| `reg_dcdc1` label (profile 0034) | the v7 DTS dropped it; vin-supply of the Wi-Fi enables | decision 0007 |
| HYM8563 as `rtc0` (profile 0037) | the kernel reads and saves the time on the external RTC | finding 0017, #106 |
| A733 CPU PLL clock driver (profile 0035) and CPU OPPs / cooling (profile 0036) | CPU frequency scaling with this board's BSP voltages | decision 0016, #89 |
| U2P0 PHY reset order (profiles 0040/0041, `dwc3.lab_u2rst`), SerDes clock 100 MHz (0038), `lab_golden=` diagnostic (0039) | xhci host reset in 0.2 ms; without it the reset took ~180 ms and timed out on 1 boot in 129 (no USB hub, Wi-Fi or USB ports) | finding 0021, #155 |
| PM5 switch for the upper USB-A port and J4 always on (profile 0042, r13) | VBUS of the ports behind the on-board hub; the USB 2.0 host series (v3 6/8) only describes the lower port's switch | finding 0029, #181 |
| AIC8800 Wi-Fi driver (out of tree) | Wi-Fi | finding 0008, #61 |

## Upstream state of the release kernel (DOD-UP-01)

Every patch of the release kernel, with its source and state: `profiles/release/README.md`
(profile patches 0001-0042) and `docs/upstream-state.md` (base, vendor queue, `series.txt`,
`patches/`).
