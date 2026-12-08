# Known limitations: Debian 13 (trixie) on the Radxa Cubie A7A

**Status: draft** (issue #57, DOD-DOC-02). Not yet reviewed by the manager. Every item cites the
record it comes from; nothing here goes beyond what those records say. Open points are marked
`TODO (#N)`.

Scope: the trixie release kernel built with `PROFILE=release scripts/build.sh` (profile `release`,
PR #77, `profiles/release/README.md` on branch `t/52-release-profile`, not merged yet).

## Does not work

| Item | State | Source |
|---|---|---|
| PCIe / NVMe | Off: `CONFIG_PCIE_SUNXI` is disabled because the PCIe driver does not build on this base. Waived for the first release (D2), stays a project goal (M5). No NVMe adapter in the lab yet. | #62, decision 0012, finding 0011, `profiles/release/README.md` |
| CPU frequency scaling | No cpufreq/OPPs for the A733 in mainline: the cores stay at the frequency the bootloader left them at. No passive thermal trips either (they need cpufreq); only the BSP critical trips (110 °C) are in the DT. Mainline/BSP CPU speed ratio: TODO (DOD-CPU-01). | findings 0006, 0007, 0010 |
| Fan | No fan control: the fan (PL9, `S_PWM0_7`) needs a PWM driver and cpufreq. | findings 0009, 0010 |
| RTC across power loss | No RTC battery is fitted on the lab board (the 2-pin `RTC` connector is empty, no coin-cell holder); the clock is set by NTP (`systemd-timesyncd`), and at boot the kernel logs `rtc-hym8563 ...: hctosys: unable to read the hardware clock`. The external HYM8563 is `rtc0` (#106), so with a battery on the `RTC` connector the kernel restores the time at boot and saves NTP time to it every 11 minutes (not tested: no battery). Behaviour without network: TODO (DOD-RTC-01). | decision 0012, `docs/definicao-de-pronto.md` (RTC-01), `docs/fontes-fotos/frente.jpg` |
| Bluetooth | Untested: `aic_btusb` has been blacklisted in every lab run so far. | #61 (DOD-BT-01), decision 0012 (D8) |

## Works, with care

| Item | What to know | Source |
|---|---|---|
| Wi-Fi (AIC8800D80, USB) | The driver is **out of tree**: it is not in the release kernel build (`patches-lab/aic8800/`). DKMS packaging, so that Wi-Fi survives a kernel update, is not done yet: TODO (#61). | finding 0008, #61, `profiles/release/README.md` |
| Wi-Fi and DRAM: antenna placement | With the radio transmitting, the DRAM lost bits on lines DQ16/DQ18 (byte 2) with the antenna in its original position; a small displacement was enough to stay clean (near-field RF coupling, hardware, not the driver nor the kernel). Recommendation: fix the antenna away from the DRAM and SoC region, or use an external antenna with a longer cable outside the enclosure. Photo of the safe position: TODO (human, #57, DOD-WIFI-03). | finding 0008 ("Antenna and serial adapter", "The TTL adapter is not the cause; the exact antenna position is") |
| Wi-Fi country | The driver starts with permissive self-managed rules (country `00`). The country is a per-installation choice through the `country_code` module parameter, not a driver default (human decision). How to set it: `docs/user-guide.md`, "Wi-Fi". | finding 0012 ("Log fixes applied and re-validated"), DOD-WIFI-04 |
| Ethernet, bidirectional load | `iperf3 --bidir` 600 s: TX 912 / RX 673 Mbit/s on mainline vs 931/933 on the BSP. Single-direction runs reach 938-939 Mbit/s. Under investigation. | #60, finding 0012 (run M), finding 0013 |
| USB J4 port | An A-DATA SD600Q USB 3 SSD failed to enumerate on hub port 2 (J4) with both the BSP and mainline; the port itself works with a flash drive. Treated as a contact/cable fault of that SSD, not a kernel issue. | findings 0009, 0012 |
| Power-on after Linux has run | With the serial adapter connected, cutting the power after Linux has run leaves the board silent on the next start (no `HELLO! BOOT0`): 0/9 starts on 2026-11-29 (PD 65 W and USB-A 5 V alike; the power supply does not matter). Cutting power at the U-Boot prompt never fails. Probable cause: phantom power through the adapter's TX line (idle at 3.3 V) into the board's RX pin, so part of the board never powers down; the exact domain was not measured. Workaround: hold TX low (break) during the cut, 5/5 (and 3/3 in a later run); the lab does it in `lab/console.py` `power_cycle()`. It was only measured with the adapter attached; whether it also happens without one was not tested. | #10, finding 0003 |

## LAB-only changes in the release kernel (DOD-KERN-02)

These ship in the release kernel but are not meant for upstream in their current form. List copied
from `profiles/release/README.md` (PR #77).

| LAB-only change | Why it is needed | Record |
|---|---|---|
| eldo1 (LPDDR5 VDD2L) pinned at 0.9 V (`patches/0006`) | boot0 programs 1.075 V; the schematic, Radxa's forum answer and the upstream DTS say 0.9 V nominal. Short lab tests passed at 0.9 V; no 24 h soak yet. If memory errors appear, go back to 1.075 V. | decision 0018, finding 0006, #64 |
| Armbian Cadence combo PHY driver + `serdes@6c00000` (cldo5) | USB 3.0 pipe clock; without it the xHCI times out | findings 0008, 0011; decision 0015 |
| `dwc3.lab_bgr` (`USB3P1_BGR = 0x00030010`) | without it the xHCI HCRST times out (-110) | findings 0008, 0011; decision 0015 |
| `dwc3.lab_softrst` (host-only soft reset as in the BSP) | the DCTL soft reset does not clear | findings 0008, 0011; decision 0015 |
| DWC3 in host mode | the USB hub and the Wi-Fi module sit behind it | finding 0011 |
| PM0/PM1 Wi-Fi enables (`regulator-fixed`) | AIC8800 power and chip enable | decision 0007 |
| serdes label glue (profile 0019) | two upstream series name the node differently | finding 0011 |
| combo PHY `dev_err_probe()` (profile 0033) | quiets the probe-deferral error | finding 0012, decision 0011 |
| AIC8800 Wi-Fi driver (out of tree) | Wi-Fi | finding 0008, #61 |

## Upstream state of the release kernel (DOD-UP-01)

TODO (#52, #57): table of every patch as merged / sent (lore link) / local-only, matching
`manifest.json`. Starting point: the patch table in `profiles/release/README.md` and
`docs/upstream-state.md`.
| Bluetooth pairing | Not tested: the lab checks controller, power and scan only (`lab/testes/bt.sh`). | decision 0018, DOD-BT-01 |
