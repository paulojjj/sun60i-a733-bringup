# Finding 0014: series 9 v6 -> v7 and series 8 v3 -> v4

Issue #51. Date: 2026-12-06. Base unchanged (`base.conf`, sunxi/for-next `abcb290978fb`).
Scratch tree: v6/v3 and v7/v4 applied on top of `series.txt` items 1-7, then `patches/`.
Data in `0014-series-v7-v4/`.

## Revisions compared

| Item | Old (pinned) | New | Message-Id of the new one |
|---|---|---|---|
| 8, Pablo Mazzini, IRQ banks | v3 RESEND, 2026-11-24 | v4, 2026-12-03 | `20261203024338.13729-1-pmazzini@gmail.com` |
| 9, Enzo Adriano, A733 + Cubie A7 DT | v6, 2026-11-26 | v7, 2026-12-03 | `20261203-a733-cubie-a7s-dt-v7-0@gmail.com` |

v7 declares base sunxi/for-next `e100b2aed274`. That commit is a descendant of our `abcb290978fb`
(`git merge-base --is-ancestor`), and the commits between them only touch A31/A33/A523/R40 and
Orange Pi Zero Plus2 files. v7 applies cleanly on our base, so **no base change is needed**.

## Series 8, v3 -> v4

- 2/3 (binding) and 3/3 (A523 DT): the resulting tree is byte-identical to v3. Only the commit
  messages changed (Fixes tags, rewording, review tags).
- 1/3 (driver), the one we carry in `patches/0001`: v4 is rebased on the pinctrl fixes branch
  (so it no longer conflicts with item 1). It still conflicts with item 2 (automatic voltage
  detection), on one context line (`io_bias_cfg_variant`). The logic changed: `irq_bank` and
  `last_bank` start at -1 instead of the v3 `last_bank >= 0` test. Comments were added to the
  A523/A733 maps. For the A733 (PA has no IRQ mux, PB..PK have 14) both versions number PB..PK
  as 0..9.
- Review: Andre Przywara gave Reviewed-by and Tested-by (A523, A733, H616) and asked LinusW to
  take it into v7.4 fixes (`95d61030-bf40-4508-9836-946333f08211@arm.com`). Alastair D'Silva
  re-tested v4 on the Orange Pi 4 Pro, covering PF6 card detect and PL edge IRQs
  (`20261203070135.3740142-1-alastair@d-silva.org`). It has not been applied yet.
- No regulator or voltage content.

**Adopted in this PR**: `series.txt` item 8 -> v4 (`-P 2-3 -v 4`). `patches/0001` was regenerated
from v4 1/3, with only the context line changed (`POW_MODE_SEL` -> `POW_AUTO`). The author, date
and the tags in the posted patch are kept, and Andre's tags come from his reply. The Fixes tags are
only the two the author sent in his reply (`20261203030308.17770-1-pmazzini@gmail.com`):
f5e2cd34b12f and 3fa025dfe1e7. b4 also collected two more (648be4cd9517, 0535bfbfa97b), but those
were suggested only by the Sashiko AI bot (`sashiko-outbox-247033@kernel.org`), so they are left
out. The bracketed note in the patch says so.

Compared with v3 (on main before this PR), the resulting tree differs only in
`prepare_function_table()` (the counting now starts at -1) and in comments. The irq_bank_map and
its use in the NCAT3 layout were already in v3 ("v3: apply irq_bank_map to the A733 register layout
too", v4 cover). So the GPIO IRQ register addressing on the A733 is the same as on main.

## Series 9, v6 -> v7

`sun60i-a733.dtsi`: the CPU and pin nodes were reordered (no change in content). `mmc2-pins` gains
PC0 and PC1. There is no change to the gmac0, pio interrupts or clocks. `sunxi.yaml` merges the
three board entries into one enum.

`sun60i-a733-cubie-a7a.dts` (full diff in `0014-series-v7-v4/v6-to-v7-a733-dtsi-a7a-dts.diff`):

| Change | Type |
|---|---|
| **eldo1 (vcc09-lpddr5, VDD2L): 900000/900000 -> 870000..1120000 uV** | **regulator constraint, gate** |
| **`vcc-pk-supply`: `reg_aldo1` (3.3 V) -> `reg_bldo1` (1.8 V)** | **I/O bank supply, gate** |
| **swout2 (vcc-io-sd-emmc-ph-usb), regulator-vcc5v, regulator-2v4: `regulator-always-on` removed** | **regulator, gate** |
| PMIC regulator nodes reordered; most `reg_*` labels and the `axp318w` label dropped (kept: aldo1, bldo1, cldo5, dcdc3, dcdc5, dcdc9, swout1, swout2) | style |
| `interrupt-parent`+`interrupts` -> `interrupts-extended` (PMIC, RTC) | style |
| RTC hym8563 IRQ: `IRQ_TYPE_EDGE_FALLING` -> `IRQ_TYPE_LEVEL_LOW` | behaviour |
| mmc0: `cap-sdio-irq` removed | behaviour |
| osc32k node renamed `clock-osc32k`, `&hosc` moved (sorting) | style |

Context for the gated items:

- eldo1: the vendor BSP measured 1075 mV (`0004-bsp/45-regulator_summary.txt`, line 105).
  `patches/0006` (LAB-ONLY, human gate approved 2026-11-29) pins it at 1.075 V because v6 would
  set 0.9 V. In v7, 1.075 V falls inside the new range, so the kernel should leave the boot0 value
  in place and `patches/0006` may become unnecessary. Dropping it is a voltage decision for the
  human. On the list:
  - Chen-Yu Tsai (`CAGb2v643D+5GhVyNSfXS94VLsOufM65--WSspg=RYsvgKMvUaQ@mail.gmail.com`) said VDD2L
    is 0.87-0.97 V for dual-rail and the same as VDD2H for single-rail operation. He suggested
    aligning the dcdc7 (vcc-dram) max with the other boards at 1.12 V (v7 still has 1.10 V) and
    offered to fix it while applying.
  - Andre (`7d9eb9dd-7c37-45f3-aaec-70356e080cc8@arm.com`) agreed, and said the eldo1 range is the
    union of the VDD2H and VDD2L ranges.
  - Enzo (`20261205-a733-dt-v7-11-reply@gmail.com`) agreed with 1.12 V.

  So the merged file may differ from v7 again.
- vcc-pk-supply: finding 0006 already recorded that the schematic feeds VCC-PK from BLDO1
  (1.8 V). v7 matches the schematic. bldo1 is not always-on, so it is now enabled through the pio.
- swout2 feeds VCC-IO/PH (the RGMII bank) and the SD card. Without always-on, it stays enabled
  only while its consumers (pio banks B/F/H and mmc0 vmmc) hold it.

Review state of v7: Rob Herring acked 1/5 (`179639744236.3263934.1743619792647968431.robh@kernel.org`).
Vinicius booted the A7Z DTB (`20261204103348.59056-1-vinicius.eduardo.pedrosa@gmail.com`). Chen-Yu
(sunxi maintainer) is discussing the A7A rails and offered to fix them while applying (message-id
above). Nothing has been applied yet. Sashiko
flagged only things that are prerequisites listed in the cover (AXP318W binding, IRQ-bank binding,
UART binding).

v7 also points to the A733 UART binding **v3** (`20261201105034.19895-1-vinicius.eduardo.pedrosa@gmail.com`).
We carry v2 (item 6). The DTB check passes with v2, because the compatible is the same.

### v7 rebase of our patches (prepared, not adopted)

- `patches/0004` (dtsi gmac0) applies unchanged.
- `patches/0005` conflicts on context only (`&hosc` moved). Rebased with `&gmac0` before `&hosc`
  and `&mdio0` before `&mmc0` (alphabetical, as v7 sorts nodes). Content is unchanged:
  `0014-series-v7-v4/v7-0005-...patch`.
- `patches/0006` does not apply (label `reg_eldo1` removed, values changed). Rebased with the
  same 1.075 V value on the `eldo1` node: `0014-series-v7-v4/v7-0006-...patch`. This keeps the
  voltage approved on 2026-11-29 exactly as it is.

## Checks (scratch tree, 2026-12-06)

`make CHECK_DTBS=y allwinner/sun60i-a733-cubie-a7a.dtb` (dtschema from `/home/paulo/venv-dt`):

| Combination | Result |
|---|---|
| v3 + v6 + `patches/` (current main) | 0 warnings |
| v4 + v6 + `patches/` (this PR) | 0 warnings |
| v4 + v7 + rebased 0004-0006 | 0 warnings |

`checkpatch.pl --strict` on the new `patches/0001` reports the same output as the old one: only
the `Assisted-by:` tag, which this base's checkpatch does not know. The v7 `0005` keeps the old
0005's result. `scripts/build.sh` with this PR: see the PR (build log and `manifest.json`).

## Recommendation

1. **Series 8 -> v4: adopt now** (this PR). There is no A733 register-addressing change compared
   with v3 (see above), and no regulator content. It is reviewed
   and tested by the A733 people, and it is the revision that v7 and the maintainers refer to.
2. **Series 9 -> v7: keep pinned at v6, `needs-human`.** v7 changes regulator constraints and
   supplies on our board (eldo1 range, VCC-PK 3.3 -> 1.8 V, always-on removed from swout2/5V/2.4V).
   Under CLAUDE.md rule 2, a human must approve that. If approved, the switch is: item 9 ->
   `20261203-a733-cubie-a7s-dt-v7-0@gmail.com -v 7`, replace `patches/0005`/`0006` with the
   two files above (or drop 0006, as a separate voltage decision), then lab boot + eth smoke.
   Because Chen-Yu may adjust the rails while applying, it may also be worth waiting for the
   applied version in sunxi/dt-for-7.5 and moving straight to it.

## Decision

2026-12-06, human, recorded on #51: **option C**. Series 9 stays at v6 until the maintainer
(Chen-Yu) applies it; then revisit with the applied version. Series 8 v4 goes ahead in PR #66
(lab boot smoke passed, see the PR). The v7 rebases in `0014-series-v7-v4/` are kept as a starting
point for that revisit.

## Related notes (from the upstream role, #56 / PR #65; not checked in this issue)

- v7's base `e100b2aed274` differs from `base.conf`. Changing `base.conf` is a human gate. As
  shown above, v7 applies on our current base, so this is not needed to adopt v7.
- Item 4 (msi-lite0 critical) has been superseded by Alastair D'Silva's GMAC v2 0/7 series.
- Item 1 is in mainline as a256b8c8083e. Both belong to separate `series.txt` updates.
