# Plan 0001 — A trustworthy DTS for the Cubie A7A

Issue: #22 (related: #6). Created 2026-11-30.

## Goal

A DTS in which **every property has a cited source and has been checked against two independent
sources**, or against a measurement on the board. Nothing goes into the DTS without that check.

Accepted sources (see `docs/fontes.md`): Radxa schematic, BSP DT, state of the running BSP
("snapshot"), component datasheets, A733 manual, series reviewed on the mailing list, and
test/measurement.

## Phase 0 — Tools

1. `lab/retrato.sh` (read-only): loaded tree (`dtc -I fs /proc/device-tree`), pinctrl,
   `clk_summary`, `regulator_summary`, GPIOs, interrupts, `iomem`, `lsusb`. Runs the same on the BSP
   and on mainline.
2. BSP × mainline comparator: what differs and what exists on only one side.
3. Traceability table (`docs/achados/0009-auditoria-dts.md`): one row per node/property, with
   columns source 1, source 2, datasheet, status (ok / differs / missing / not verifiable), evidence.
4. Source library (`docs/fontes.md`): document, revision, origin, hash, public or not, and what it
   supports. Documents under NDA or leaked **do not** go into the repository, only the reference and
   the hash; upstream patches must not depend on them.
5. Identify the assembled chips. The **LPDDR5 memory** is missing: ask the human for a photo of the
   markings.

## Phase 1 — Audit of the current DTS

- First: the researcher checks whether Enzo's v7 has been posted and what it fixes.
- Order: power (regulators, `vcc-*-supply`) → pins and GPIOs → clocks → peripherals.
- Rule: an electrical value (voltage, timing, delay) is only "ok" within the datasheet range.
  A datasheet that disagrees with the BSP/schematic becomes a discrepancy to investigate; it does
  not win on its own.

## Phase 2 — Known fixes

| Item | Action | Human gate |
|---|---|---|
| vcc-pk-supply (ALDO1 3.3 V; schematic says BLDO1 1.8 V) | Adopt Enzo's v7 | No, if it only swaps the series |
| eldo1 (DTS 0.9 V; boot0 1.075 V) | LPDDR5 datasheet first; then test with `memtester` | **Yes** (voltage) |
| Phase 1 discrepancies | One issue per discrepancy | Regulator/voltage: yes |

Hypothesis to confirm in the datasheet (not a fact): in the LPDDR5 standard, VDD2H ≈ 1.05 V and
VDD2L ≈ 0.9 V, and some memories allow tying VDD2L to VDD2H — which would explain the 1.075 V of
boot0.

## Phase 3 — Additions, by priority

1. Wi-Fi: PM0 (power switch) and PM1 (WL-REG-ON) following the mainline pattern (fixed regulator +
   power sequence). Sources: schematic V1.10, BSP DT, finding 0008. **Human gate.**
2. PCIe/NVMe: Alastair D'Silva's series (M5).
3. Extras that the schematic shows (LEDs, buttons, sensors): list them and the human chooses.
4. CPU frequency (frequency/voltage table). **Human gate.**

Entry criteria for each item: schematic + BSP agree, test on the board, `dtbs_check` with no new
warnings.

## Phase 4 — Review of the bring-up with the new DTS

Request from the human (2026-11-30): many lab workarounds were made when the DTS still had gaps.
With the complete DTS, each one must be **retested without the workaround**: what is still needed
stays (with the reason), and the rest goes.

| workaround | where | why it exists | how to tell if it is still needed |
|---|---|---|---|
| `USB3P1_BGR = 0x00030010` and host-only soft reset of the DWC3 | LAB hacks in `core.c` (`../wt/wifi-k`) | without them the DWC3 did not come up ("not a DesignWare") or the xHCI hung at HCRST | rebase onto Alastair's USB 3 series; remove one hack at a time |
| Armbian's Combo PHY driver (`..._LAB`) | `../wt/wifi-k` | USB 3 pipe clock | replace with the driver from Alastair's series |
| Wi-Fi depends on the DWC3 | LAB DTS | the hub (and the Wi-Fi behind it) sits on the DWC3's USB2 pair | check whether EHCI/OHCI + VBUS (the Phase 3 patch) are enough for the hub and Wi-Fi, without the DWC3 |
| KASAN kernel | `/boot/teste` | diagnosing the corruption (finding 0008) | go back to the normal kernel; the cause was RF |
| `0006-LAB-ONLY` eldo1 1.075 V | `patches/` | Andre's DTS uses 0.9 V | Radxa's reply (draft 0001) |
| `mem=`, `slub_debug`, `eldo09` entries in extlinux | board | corruption tests | remove the ones that are no longer useful |
| `lab,dma-32bit` | kernel #11 | hypothesis discarded | remove |
| systemd watchdog (`RuntimeWatchdogSec=15`) | `prep-placa.sh` | M0 | check against the watchdog node in the DTS |

Output: a finding with the "before × after" table and the list of workarounds that become patches
or go away.

**Done 2026-11-30: finding 0011 (issue #29).** Still needed: Armbian combo PHY, `USB3P1_BGR`,
host-only soft reset, DWC3 + PM0/PM1. Removed: KASAN, `lab,dma-32bit`. Kept: systemd watchdog.
Open: eldo1 (Radxa), extlinux cleanup.

## Phase 5 — Validation

`dtbs_check` and `checkpatch --strict` clean; lab regression (boot, serial, Ethernet, USB, Wi-Fi)
on every change; mainline × BSP snapshot with no unexplained difference; manager review.

## Phase 6 — Community

Drafts (upstream role) for Enzo/Andre: discrepancies (eldo1, Wi-Fi) and patches for the additions.
Sent only by the human.

Agreed order (2026-11-30): the human review of the patches (VBUS, watchdog, THS…) and the report
to Radxa are left for the end of the DTS work, in this phase.
