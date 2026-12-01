# 0003 — Kernel base: pinned sunxi/for-next + upstream series (base B)

Date: 2026-11-29 · Proposed by: Claude (kernel-dev), issue #16 · Supersedes 0002 ·
**Human approval: pending (PR merge)**

## Context

0002 chose v7.2.7 + the Armbian PR #10712 queue. The queue has been idle since 2026-10-07, and
upstream has moved faster than it. The researcher's report (2026-11-29) showed:

- the **Cubie A7A DTS** already exists upstream, by Andre Przywara (2026-11-26), and went into Enzo Adriano's
  v6 series, which brings the `sun60i-a733.dtsi` common to A7A, A7S and A7Z;
- the **GMAC210** (Ethernet) by Jerome Brunet was validated by him **on the A7A** (net-next v3);
- the **AXP318W** reached v9, with reviews from Chen-Yu Tsai and Mark Brown;
- the A733 pinctrl and clock fixes are already under review, several with `Tested-by` on A7S,
  A7Z and Orange Pi 4 Pro;
- PCIe and USB (Alastair D'Silva) are also under review.

On 2026-11-29 the human chose **option B**: replace the Armbian queue with `sunxi/for-next`
pinned to a commit, plus the upstream series applied with `b4 shazam`. With this, the project's goal
becomes **validating the A7A and contributing tests** (`Tested-by`, lab data), keeping in
`patches/` only what is ours.

## Decision

**Base:** `https://git.kernel.org/pub/scm/linux/kernel/git/sunxi/linux.git`, commit
`abcb290978fbfddb56fc77171918dd8b8ef3e81b` ("Merge branch 'sunxi/dt-for-7.5' into
sunxi/for-next", v7.4-rc1 + sunxi). It is the base declared by Enzo's v6. `build.sh` now accepts
a SHA in `BASE_REF` (fetching with `fetch --depth 1 <sha>`).

**Series** (`series.txt`, in this order, each with `b4 shazam --add-link`):

| # | Series | Version / date | Message-id | Patches |
|---|---|---|---|---|
| 1 | pinctrl: sunxi: a733: do not switch the mux to read IRQ lines (Vinicius Pedrosa) | 2026-11-10 | `20261110130157.112155-1-vinicius.eduardo.pedrosa@gmail.com` | 1 |
| 2 | pinctrl: sunxi: use automatic voltage detection on A733 (Enzo Adriano) | v4, 2026-11-26 | `20261125-a733-pinctrl-v4@gmail.com` | 1 |
| 3 | clk: sunxi-ng: a733: Keep SCP firmware bus clocks enabled (Enzo Adriano) | v2, 2026-11-12 | `20261112-a733-fwclk-v2@gmail.com` | 1 |
| 4 | clk: sunxi-ng: a733: Mark msi-lite0 clocks as critical (Alastair D'Silva) | 2026-11-26 | `20261126071251.2671198-1-alastair@d-silva.org` | 1 |
| 5 | regulator: Add X-Powers AXP318W PMIC support (Jerome Brunet) | v9, 2026-11-27 | `20261127-axp318-regulator-v9-0-986b68f3c4a0@baylibre.com` | 1-4 (`-P 1-4`) |
| 6 | serial: 8250_dw: Allwinner A733 UART support (Vinicius Pedrosa) | v2, 2026-10-19 | `cover.1792439398.git.vinicius.eduardo.pedrosa@gmail.com` | 4 |
| 7 | net: stmmac: Add support for Allwinner A733 GMAC210 (Jerome Brunet) | net-next v3, 2026-09-23 | `20260923-allwinner-a733-gmac-support-v3-0-15735155a789@baylibre.com` | 2-5 (`-P 2-5`) |
| 8 | pinctrl: sunxi: number the IRQ banks from the first one that has IRQs (Pablo Mazzini) | v3 RESEND, 2026-11-24 | `20261124215048.42074-1-pmazzini@gmail.com` | 2-3 (`-P 2-3`) |
| 9 | arm64: dts: allwinner: add A733 and Radxa Cubie A7 support (Enzo Adriano; A7A by Andre Przywara) | v6, 2026-11-26 | `20261126-a733-cubie-a7s-dt-v6-0@gmail.com` | 5 |

Patches 1/3 of item 8, 5/5 of item 5 and 1/5 of item 7 **do not apply as posted**: only one
context line differs (details in finding 0006). They go rebased in `patches/`, with the added
and removed lines identical to the original and a `[a733-bringup: ...]` note.

**Our patches** (`patches/`, applied after the series):

| File | What it is |
|---|---|
| `0001-pinctrl-sunxi-dt-number-the-IRQ-banks-from-the-first.patch` | Mazzini v3 1/3, rebased (original author) |
| `0002-regulator-axp20x-add-support-for-the-AXP318W.patch` | AXP318W v9 5/5, rebased (original author) |
| `0003-dt-bindings-net-sun8i-emac-Add-A733-GMAC210-compatib.patch` | GMAC210 v3 1/5, rebased (original author) |
| `0004-arm64-dts-allwinner-a733-add-GMAC0-Ethernet-controll.patch` | **ours**: `gmac0` node + `rgmii0_pins` in `sun60i-a733.dtsi` |
| `0005-arm64-dts-allwinner-cubie-a7a-enable-GMAC0-Ethernet.patch` | **ours**: GMAC0 + PHY on the A7A (Jerome's values) |

`VENDOR_DIRS` stays empty. `vendor/armbian-pr10712` remains in the repository as a reference.

**Config:** the same `config/00-base-armbian-edge-7.2.config.ref` with `olddefconfig`. In the
`config/a733-bringup.config` fragment, `PCIE_SUN55I_RC` goes out (it does not exist in this base) and
`EEPROM_AT24=y` comes in (reason in finding 0006, "Risks").

## Consequences

- We are aligned with what is going into mainline. What the lab measures becomes `Tested-by` directly on the
  series under review: GMAC210, AXP318W, pinctrl, DT v6/v7.
- **Regulators:** the A7A's DTS is now Andre's, with **all** the AXP318W rails and voltage
  constraints. The regulator core **writes** to the PMIC when the current voltage is outside the range
  (`apply_uV`) and turns off rails without `always-on` and without a consumer 30 s after boot. The table and
  the divergences from the BSP are in finding 0006. **The first boot depends on human review
  of that table**, above all of `eldo1` (LPDDR5 VDD2L): the DTS fixes 0.9 V, and the BSP runs at 1.075 V.
- The kernel goes up from 7.2 to 7.4-rc1 (development base, not stable). This is acceptable for
  bring-up, and the lab's safe kernel remains the BSP.
- The series change version often. Each update is a PR that swaps the message-id in
  `series.txt` and redoes the build. When a series is accepted into `sunxi/for-next`, it leaves
  `series.txt` and the base SHA advances.
- The three rebased patches in `patches/0001-0003` are temporary: they go away when the authors
  rebase.
- PR #15 (own DTS on top of the old queue) stays as a reference. The sources it gathered
  (schematic, PHY straps, delays) were reused in patch 0005.

## What stays out and when it comes in

| Item | Message-id | When |
|---|---|---|
| PCIe (Alastair D'Silva) | `20261125062948.1234677-1-alastair@d-silva.org` | M5, when there is an NVMe adapter |
| USB (Alastair D'Silva) | `20261127073231.1776847-1-alastair@d-silva.org`, `20261127100808.2292229-1-alastair@d-silva.org` | after M2, if the lab needs USB (the A7A's Wi-Fi is USB) |
| Maxio MAE0621A PHY driver v3 (Andre Przywara) | `20260926225625.25969-1-andre.przywara@arm.com` | M3, if the Generic PHY is not enough (EEE, LEDs, PHY delays) |
| Enzo's v7 (A7A with `vcc-pk-supply = bldo1`, `clock-osc32k`, pins PC0/PC1 on mmc2) | — | when posted: direct swap in `series.txt` |
| Resend of GMAC210 (Jerome) and his official DT node | — | when out: swap item 7 and, if his node comes, drop our 0004/0005 |
| Watchdog node, BL31 `reserved-memory`, OPPs/cpufreq | — | do not exist upstream yet; see risks in finding 0006 |

## Proposed revision of the SPEC goals (suggested text; editing the SPEC is a human gate)

Suggestion for section 1 ("In scope"):

> **In scope:** kernel `sunxi/for-next` pinned to a commit (decision 0003) + the A733 series under review,
> applied with `b4`, + our patches; validation of the Cubie A7A with lab data; gigabit
> Ethernet (P1); PCIe/NVMe (P2, depends on Alastair's series and an adapter); basic stability (boot,
> microSD, USB, temperature, reboot); `Tested-by:`, reports and, where something is missing
> upstream, our own patches.

Suggestion for section 2 (goals), keeping the current numbers and adding:

| Area | Criterion | How to measure |
|---|---|---|
| Upstream | A7A `Tested-by` sent (by the human) for GMAC210, AXP318W and the A733 DT | lore link |
| Base | rebase for each new version of the series within 1 week, with a green build | PR + `manifest.json` |

And on the current "Upstream" line: replace "patch sent and answered by a maintainer" with "`Tested-by` or
patch sent and answered by a maintainer".

Suggestion for section 6 (milestones):

- **M3 Ethernet**: goes from "BSP × mainline, patch" to "validate Jerome's GMAC210 on the A7A
  (delays 1620/1800 ps, EEE) and report".
- **M4 Community**: `Tested-by` on the series + the A7A's GMAC0 node (patches 0004/0005), if Jerome
  does not send his.
- **M5 PCIe/NVMe**: "test Alastair's series"; port from the BSP only if they do not work.

Suggestion for section 9: mark "Kernel base" as decided by 0003 (after the merge).
