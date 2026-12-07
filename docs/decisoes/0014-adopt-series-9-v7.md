# 0014 — Adopt series 9 v7 (A733 + Cubie A7 DT) before it is applied

- **Date:** 2026-12-06
- **Decided by:** the human (gate "change a voltage or regulator in the device tree", rule 2 of
  CLAUDE.md), recorded on issue #51. It supersedes the earlier "option C" (stay on v6 until the
  sunxi maintainer applies the series), decided the same day.
- **Context:** finding 0014. v7 (`20261203-a733-cubie-a7s-dt-v7-0@gmail.com`) changes PMIC
  constraints and supplies of the A7A DTS. Checked on 2026-12-07 before adopting it: `b4 am -c`
  finds no newer revision, and `sunxi/for-next` is still at `e100b2aed274` (v7's declared base),
  so the series is not applied yet. v7 applies on our `base.conf` without a base change.

## Decision

- `series.txt` item 9 goes to **v7** (`-v 7`). `patches/0005` (gmac0 on the A7A) and
  `patches/0006` (LAB-ONLY eldo1 = 1.075 V) are replaced by their v7 rebases from
  `docs/achados/0014-series-v7-v4/` (content unchanged, context only).
- The rollout is careful and tested on the **test entry only**; the safe BSP entry is not touched.
  The first boot is done **with the serial adapter**.
  - **Step 1a:** v7 + `patches/0006` (eldo1 pinned at 1.075 V, no real voltage change).
  - **Step 1b:** v7 without `patches/0006`. v7's eldo1 range is 0.87–1.12 V, so the kernel should
    keep boot0's 1.075 V. Check it in `regulator_summary`. Dropping `patches/0006` from the queue
    is a separate step after 1b passes; eldo1 at 0.9 V is **not** part of this decision (see #64).
- vcc-pk is now described as bldo1 at 1.8 V, which matches the schematic (finding 0006). No real
  voltage change: the rail is already 1.8 V.

## `regulator-always-on` removed in v7: consumers

Source: v7 5/5 (`sun60i-a733-cubie-a7a.dts`) and the Radxa schematic (finding 0009, p. 4).

| Regulator | What it is | Consumers in the DT | Risk |
|---|---|---|---|
| `swout2` (vcc-io-sd-emmc-ph-usb) | AXP318W SWOUT2 switch (`VCC-CARD`, `VCC-3V3`, `VCC-eMMC`) | `mmc0` `vmmc-supply` (SD card = rootfs), pio `vcc-pb`, `vcc-pf`, `vcc-ph` (PH = RGMII bank) | **real**: if every consumer released it, the SD card and the RGMII pins would lose power |
| `vcc-5v` | `regulator-fixed`, USB-C 5 V input | PMIC input supplies, `vcc-2v4` | none: no enable GPIO, the kernel cannot switch it |
| `vcc-2v4` (`ldo-input`) | `regulator-fixed`, discrete SY8089A | PMIC `bldoin`/`cldoin` | none: no enable GPIO |

Check after boot (both steps): after late regulator cleanup (~30 s after boot), swout2 is still
enabled with its consumers listed in `regulator_summary`, and SD, Ethernet, USB and Wi-Fi still
work.

## Consequences

- Our DT follows the revision the maintainers are reviewing; the merged file may still change
  (Chen-Yu offered to adjust the A7A rails while applying, finding 0014). Re-check when it lands.
- If 1a or 1b fails, revert `series.txt` item 9 to v6 and the two patches (git revert of the PR).
