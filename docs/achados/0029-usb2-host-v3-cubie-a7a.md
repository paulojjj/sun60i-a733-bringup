# 0029 — USB 2.0 host v3 (Alastair D'Silva) on the Cubie A7A: works, clock and VBUS owned by the drivers (#181)

Date: 2026-12-14. Board: Cubie A7A V1.10. Issue #181, M7 plan step 5 (DOD-UP2-01).

## What was tested

"Add Allwinner A733 USB 2.0 host support" v3 (`20261213013127.3204917-1-alastair@d-silva.org`),
patches 1-4 and 6/8 (`sun60i-a733-cubie-a7a: Enable USB 2.0 host`). The cover says the A7A, A7S
and A7Z patches are only compile- and dtbs_check-tested from the schematics; this is the first
boot of 6/8 on an A7A. `b4 am -c` (2026-12-14): no newer revision. Thread: 12 messages, Enzo
Adriano's schematic review of 7/8 (A7S, not booted) and sashiko-bot; no hardware test on a Radxa board.

Kernels (same base v7.4-rc6 + sunxi/for-next c9700803 + `series.txt` items 1-11):

| Side | Kernel | USB 2.0 host |
|---|---|---|
| A (control) | r12 `7.4.0-rc6-a733bringup-r12+` (entry `trixie-pkg-prev`) | v1 profile 0015/0016/0018 + our 0020: `generic-ehci/ohci`, `CLK_MBUS_MSI_LITE2` marked critical, our VBUS regulators |
| B | r13 `7.4.0-rc6-a733bringup-r13+` (entry `trixie-pkg`, kernel head `867fa7836`) | v3 1-4, 6 (`series.txt` item 12) + LAB 0042 (PM5 switch only, upper USB-A/J4 behind the DWC3 hub) |

r13 was assembled by hand from the r12 tree (3 context conflicts in `sun60i-a733.dtsi` and the
A7A dts, resolved keeping both sides; LAB 0036 lost its `cpupll` node in the conflict and it was
put back). `patches/0004`, `patches/0005` and profile 0036 got context refreshes only (same +/-
lines). The two `patches-lab/m7-step2` LAB switches are in both kernels, off by default.
Reproduction check: `vendor/` + `scripts/apply-series.sh` + `patches/` + `profiles/release/patches/`
from this branch give the same tree as the tested r13 except for those two LAB switches (only
`phy-sun4i-usb.c` differs). Profile 0032 also got a context refresh (same code). `b4 shazam` applies
the prerequisite series listed in the v3 cover (A733 DT v7, already in the base) and fails, so
`series.txt` item 12 uses the new `--no-prereqs` flag of `apply-series.sh` (`b4 am` + `git am`).

Schematic check before the test: PL2 = `USB0-DRVVBUS` -> SGM2576 U2 -> VBUS of the lower USB-A port,
whose USB 2.0 pair is USB1 = EHCI1/OHCI1 (finding 0009, V1.10 p. 14). Matches 6/8 (`r_pio 0 2`,
active high). 6/8 does not describe PM5 (upper USB-A and J4): those ports are behind the on-board
hub on the DWC3, outside the USB 2.0 host series.

## Campaign (`dados-0029/`)

Test `lab/testes/usb2host.sh` on both sides: cmdline (no `clk_ignore_unused`), `clk_summary`,
regulators, PL2/PM5 pin registers, boot enumeration errors, the Kingston DataTraveler 2.0
(13fe:1d00, lower USB-A) on EHCI1 at 480M, three 128 MiB `dd` reads with `iflag=direct`, and 50
EHCI1/OHCI1 unbind/rebind cycles. 3 rounds alternating A and B, each after a software reboot
(`systemctl reboot` through `lab/console.py`), 2026-12-14 19:35-19:59 UTC.

| | A (r12, v1) | B (r13, v3) |
|---|---|---|
| boots | 3/3 | 3/3 |
| `clk_ignore_unused` in cmdline | no | no |
| boot enumeration errors (EHCI1/OHCI1) | 0, 0, 0 | 0, 0, 0 |
| stick on EHCI1 at 480M | 3/3 | 3/3 |
| read (MB/s, 9 reads each side) | 11.1-11.3 | 11.2-11.4 |
| rebind cycles | 150/150 | 150/150 |
| `mbus-msi-lite2` enable count | 1, consumer "deviceless" (`CLK_IS_CRITICAL`) | 2, consumer `usb@4200000` (EHCI1 + OHCI1) |
| VBUS regulator | `vcc5v0-usb30-otg` (ours) | `usb1-vbus` (6/8), 1 user |

The read speed is the stick's limit (same on both sides).

## Why equal results are not a void test here

Both sides pass, so the point that differs had to be checked directly: who holds the clock and VBUS.
On r13 (`unbind-check-r13.txt`), with EHCI1 and OHCI1 unbound:
`mbus-msi-lite2` 2 -> **0**, `bus-ehci1`/`bus-ohci1` -> 0, `usb1-vbus` -> disabled, **PL2 data 1 -> 0**.
After the rebind all return and the stick enumerates. So on r13 the clock is really gated and
VBUS really switched off on every one of the 150 cycles (not left on by U-Boot, which turns PL2 on
during its own USB scan, finding 0009), and the device came back at 480M every time. On r12 the
clock stays enabled (critical), so r12 never exercised that path.

## Not covered

Cold boots; OHCI1 with a full/low-speed device (none attached); EHCI0/OHCI0 (disabled on the A7A,
USB-C OTG); the A7S/A7Z patches; `dtbs_check` W=2 (Enzo Adriano already reported the
`usb1_vbus-supply` property-name DTC warning, which comes from the existing PHY binding).
`dtbs_check` W=1 of the A7A DTB: no warning on the usbphy/EHCI/OHCI/VBUS nodes (other warnings are
from LAB patches and existed before).

## One recovery during the campaign

The first start ran from the vendor BSP ("seguro") and the board did not come back after the
software reboot (no BOOT0, issue #10). One power cycle (allowed for a hang) into r12, then the
campaign ran from r12 with software reboots only. Logs in `dados-0029/aborted/`.

## Upstream

Tested-by (draft 0005) sent on 2026-12-14 after the human reviewed and expressly authorized that
e-mail (rule 4): `<20261214212513.6929-1-paulojjj@gmail.com>`.
Our profile 0020 (human SoB, never posted) is superseded by 6/8 for PL2/EHCI1/OHCI1; the PM5 part
stays LAB (0042). DOD-UP2-03 decision for 0020: drop in favour of 6/8.
