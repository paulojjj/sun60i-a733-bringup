# Upstream state of the kernel patches (DOD-UP-01)

Issue #56; rechecked for #72 on 2026-12-06 (evening). Checked against lore.kernel.org (`b4 am` / `b4 mbox` of each thread, plus a
subject search on lore) and git.kernel.org (`torvalds/linux` @ v7.4-rc6 `292ac9b693`, `net` `6902a2bb70`, `net-next` `76c4fde245`,
`linusw/linux-pinctrl` fixes `2a670cba36` / for-next `46b7a5556e`, `sunxi/for-next` `e100b2aed2`,
`thermal/linux-next` `f79e51c70e`, `clk-next`, `regulator` for-next, `usb-next`, `phy` next, `pci` next,
`tty-next`: subject and path log search from our base). linux-next could not be fetched shallow this
time; the subsystem trees above are what feeds it.
This is the UP-01 table that DOC-02 (known limitations) will include.

Scope: every item of `series.txt` and every file of `patches/` on `main` @ `0b63a6c` (includes
`patches/0007` from #20 / PR #63; since #67 replaced by `series.txt` item 10, net 686b5f47f8cc), on top of the base in `base.conf` (sunxi/for-next @
`abcb290978fb`). The `patches-lab/` queues are listed separately at the end, because whether they
ship depends on the release `manifest.json` (#52).

States: **mainline** (in `torvalds/linux`), **maintainer tree** (applied, not yet in mainline),
**under review** (posted, not applied), **superseded** (the author replaced it with another
approach), **local-only** (ours, not posted yet), **lab-only** (never goes upstream).

## Release kernel: `series.txt` + `patches/`

| # | Item | Author | Revision we use | Latest on lore (2026-12-06) | State | Link | What we need to do |
|---|---|---|---|---|---|---|---|
| S1 | pinctrl: sunxi: a733: do not switch the mux to read IRQ lines | Vinicius Pedrosa | v1 (2026-11-10) | v1 | **mainline** since v7.4-rc6 (`a256b8c8083e`, applied for fixes by Linus Walleij on 2026-11-25; not in our base) | [lore](https://lore.kernel.org/r/20261110130157.112155-1-vinicius.eduardo.pedrosa@gmail.com) | Drop from `series.txt` once the base is v7.4-rc6 or later. |
| S2 | pinctrl: sunxi: use automatic voltage detection on A733 | Enzo Adriano | v4 (2026-11-26) | v4 (Reviewed-by Andre Przywara, Alastair D'Silva) | **maintainer tree (announced)**: Linus Walleij replied "Patch applied for fixes!" on 2026-12-05; not yet visible in `linusw/linux-pinctrl` `fixes` (tip `2a670cba36`, 2026-12-03) | [lore](https://lore.kernel.org/r/20261125-a733-pinctrl-v4@gmail.com) | Nothing; drop when the base contains it (likely v7.4-rc7 or v7.5-rc1). |
| S3 | clk: sunxi-ng: a733: Keep SCP firmware bus clocks enabled | Enzo Adriano | v2 (2026-11-12) | v2 (discussion with Chen-Yu Tsai, last reply 2026-11-19) | under review | [lore](https://lore.kernel.org/r/20261112-a733-fwclk-v2@gmail.com) | Nothing; follow the thread. |
| S4 | clk: sunxi-ng: a733: Mark msi-lite0 clocks as critical | Alastair D'Silva | v1 (2026-11-26) | v1; the author replaced it with explicit MSI-Lite0 clocks in the GMAC binding/driver/DT (series "dwmac-sun55i: Enable Orange Pi 4 Pro GMAC0 Ethernet" v2, 2026-11-30, patches 2, 5, 6) | **superseded** (still in our build) | [v1](https://lore.kernel.org/r/20261126071251.2671198-1-alastair@d-silva.org), [replacement](https://lore.kernel.org/r/20261130013002.3513695-1-alastair@d-silva.org) | Kernel-dev: when the GMAC series is updated, move to the explicit-clock approach and drop S4 (would also change `patches/0004`). |
| S5 | regulator: Add X-Powers AXP318W PMIC support, patches 1-4 | Jerome Brunet (5/5 by Andre Przywara) | v9 (2026-11-27) | v9 (Tested-by Alastair D'Silva, Norman Herms) | under review | [lore](https://lore.kernel.org/r/20261127-axp318-regulator-v9-0-986b68f3c4a0@baylibre.com) | Nothing; 5/5 carried as `patches/0002`. |
| S6 | serial: 8250_dw: Allwinner A733 UART support | Vinicius Pedrosa | v2 (2026-10-19) | driver patches v2 (author, 2026-12-01: next revision will carry a divisor fix); the binding was split out as a standalone v3 (2026-12-01, Tested-by Alastair D'Silva 2026-12-02) | under review | [v2](https://lore.kernel.org/r/cover.1792439398.git.vinicius.eduardo.pedrosa@gmail.com), [binding v3](https://lore.kernel.org/r/20261201105034.19895-1-vinicius.eduardo.pedrosa@gmail.com) | Kernel-dev (#51): the DT v7 lists the binding v3 as a schema prerequisite; check whether to take it. |
| S7 | net: stmmac: Add support for Allwinner A733 GMAC210, patches 2-5 | Jerome Brunet | net-next v3 (2026-09-23) | v3; **no v4 as of 2026-12-06** (author on 2026-11-27: "I'll resend the series soon"); not in `net-next`. Alastair D'Silva's v2 0/7 (2026-11-30) is built on top of it | under review | [lore](https://lore.kernel.org/r/20260923-allwinner-a733-gmac-support-v3-0-15735155a789@baylibre.com) | Replace with the new revision when it is posted. |
| S8 | pinctrl: sunxi: number the IRQ banks from the first one that has IRQs, patches 2-3 | Pablo Mazzini | **v4** (2026-12-03), pinned `-v 4` since #51 | v4 (Reviewed-by and Tested-by Andre Przywara and Alastair D'Silva, 2026-12-03) | under review | [v3](https://lore.kernel.org/r/20261124215048.42074-1-pmazzini@gmail.com), [v4](https://lore.kernel.org/r/20261203024338.13729-1-pmazzini@gmail.com) | Nothing; done in #51. |
| S9 | arm64: dts: allwinner: add A733 and Radxa Cubie A7 support (A7A board file by Andre Przywara as 5/5) | Enzo Adriano | v6 (2026-11-26), pinned `-v 6` | **v7** (2026-12-03): declares a newer base, sunxi/for-next `e100b2aed274`, and lists AXP318W v9 3/5, IRQ banks v4 2/3 and UART binding v3 as schema prerequisites. Acked-by Rob Herring (2026-12-04); Chen-Yu Tsai (sunxi maintainer) offered to raise the A7A VDD2H (vcc-dram) max to 1.12 V "while applying", agreed by Andre Przywara and Enzo Adriano (2026-12-06) | under review, **likely to be applied to sunxi soon** (not in `sunxi/for-next` `e100b2aed2` yet) | [v6](https://lore.kernel.org/r/20261126-a733-cubie-a7s-dt-v6-0@gmail.com), [v7](https://lore.kernel.org/r/20261203-a733-cubie-a7s-dt-v7-0@gmail.com) | Adopted: v7 pinned `-v 7` (PR #69, decision 0014), lab step 1a passed 2026-12-07. Re-check when it is applied to `sunxi/for-next`: the applied A7A DTS will differ from v7 as posted (VDD2H max 1.12 V). |
| P0001 | pinctrl: sunxi: dt: number the IRQ banks from the first one that has IRQs | Pablo Mazzini (rebased by us) | S8 v4 1/3, rebased over S1+S2 | v4 1/3 | under review (as S8) | [v4 1/3](https://patch.msgid.link/20261203024338.13729-2-pmazzini@gmail.com) | Drop when S8 applies cleanly (after S2 is in the base). |
| P0002 | regulator: axp20x: add support for the AXP318W | Andre Przywara | S5 v9 5/5, rebased (one context line) | v9 | under review (as S5) | [v9 5/5](https://patch.msgid.link/20261127-axp318-regulator-v9-5-986b68f3c4a0@baylibre.com) | Drop when S5 applies cleanly to our base. Note: mainline `29219e5254` ("regulator: axp20x: AXP313A: set ramp_delay", v7.4-rc) touches the same file; expect context drift when the base moves. |
| P0003 | dt-bindings: net: sun8i-emac: Add A733 GMAC210 compatible | Jerome Brunet | S7 v3 1/5, rebased (one context line) | v3 | under review (as S7) | [v3 1/5](https://patch.msgid.link/20260923-allwinner-a733-gmac-support-v3-1-15735155a789@baylibre.com) | Drop when S7 is updated. |
| P0004 | arm64: dts: allwinner: a733: add GMAC0 Ethernet controller | ours (from Jerome Brunet's DT example) | local | — (Alastair D'Silva's v2 6/7 adds a GMAC0 node for the Orange Pi 4 Pro) | **local-only**: depends on S7 and S9; overlaps Alastair's 6/7 | [example](https://github.com/jbrun3t/linux/commit/aa6f3a5ce4cd6e09ff9be1828915bfe8e87c57df) | Upstream (human gate, decision 0013): once S7/S9 settle, align with Alastair's node (offer `Tested-by` on Cubie A7A, or post ours). |
| P0005 | arm64: dts: allwinner: cubie-a7a: enable GMAC0 Ethernet | ours | local | — | **local-only**: depends on P0004 and S9; Ethernet validated in finding 0012 | — | Upstream (human gate): post after P0004/S9, citing finding 0012. |
| P0006 | LAB-ONLY: cubie-a7a: keep eldo1 at 1.075 V | ours | local | — (S9 v7 gives ELDO1 a 0.87-1.12 V range) | **lab-only** (decision 0019, factory value; 0.9 V tested in decision 0018) | — | Never upstream; drop if the board DTS ever fixes ELDO1. |
| S10 | net: stmmac: Clear DMA errors for multi-channel interrupts (v3) | Maxime Chevallier | applied in `net` 2026-11-18 as 686b5f47f8cc | — | **mainline** since v7.4-rc4 (686b5f47f8cc; not in our base) | [lore](https://lore.kernel.org/netdev/20261113103236.2184751-1-maxime.chevallier@bootlin.com/) | Carried as `series.txt` item 10 (v3 posting); drop when the base is v7.4-rc4 or later. Our own `[PATCH net]` ([lore](https://lore.kernel.org/r/20261206201447.29596-1-paulojjj@gmail.com)) duplicated it and was withdrawn (reply `<20261206220504.26029-1-paulojjj@gmail.com>`), issue #67. Finding 0012. |

Not in mainline nor in any maintainer tree (git.kernel.org log search, 2026-12-06): S3-S9 and P0001-P0006.
Mainline: S1 (v7.4-rc6) and S10 (v7.4-rc4). S2 announced as applied for pinctrl fixes (2026-12-05), not pushed yet.
**Update 2026-12-07 (#93, decision 0017):** the base is now v7.4-rc6 (292ac9b693fa) plus
`vendor/sunxi-for-next` (sunxi/for-next c9700803, 72 commits after v7.4-rc1, decision 0023; was 4ea3d6cc with 56). S1 and S10 are dropped
from `series.txt` (in rc6). P0002 got a context refresh (rc6 `devm_kzalloc_obj`); code lines and the
human's Signed-off-by are unchanged, but the human must re-check it before any resend. S2 is still
not in the base.

## Release profile `profiles/release/patches/` (#52, branch `t/52-release-profile`)

**CPU DVFS (#89, decision 0016, LAB-only):** `0035` A733 CPU PLL clock driver (port of the BSP
`ccu-sun60iw2-cpupll.c`) and `0036` DT (cpupll node, OPP tables with this board's BSP voltages,
power_allocator CPU cooling).

**USB3 host reset (#155, finding 0021, LAB-only):** `0038` SerDes clock 100 MHz as in the BSP (no
measurable effect), `0039` `lab_golden=` diagnostic, `0040`/`0041` `dwc3.lab_u2rst` (on): the U2P0
PHY leaves SIDDQ while still in reset, so the xhci HCRST takes 0.2 ms instead of ~180 ms. Existing
work: Armbian sun60iw2-7.3 patch 0213 does the same in the USB 2 PHY driver (finding 0020);
mainline and lore not checked for it yet (lore refuses scripted requests). Not for upstream as a
DWC3 register poke.

Search for existing upstream work (global rule), 2026-12-08, via web search of LKML mirrors
(lkml.iu.edu, lists.infradead.org, ratatoskr.run, lwn.net/ml; lore.kernel.org is not reachable from
the lab VM): terms "A733"/"sun60i" with "cpufreq", "cpu pll", "cpupll", "CPU clocks".
- No A733 CPU clock or cpufreq posting found. Junhui Liu's A733 CCU/PRCM series (RFC 2026-03 to v6
  2026-10-09; in our vendor queue) covers the main and PRCM CCUs only.
- **Model to follow:** Andre Przywara, "[PATCH v3 0/4] arm64: allwinner: a523: Enable CPU clocks"
  (2026-09-26, `<20260925225112.14081-1-andre.przywara@arm.com>`,
  https://lwn.net/ml/all/20260925225112.14081-1-andre.przywara@arm.com/), still under review (open
  binding-header naming comment from Krzysztof Kozlowski, 2026-10-06). A separate CPU CCU
  (`allwinner,sun55i-a523-cpu-ccu`, `ccu-sun55i-a523-cpu.c`) in sunxi-ng: PLLs with update bit 26
  and lock bit 28, P divider and cluster mux in a second register, and a `ccu_mux_notifier` that
  parks each cluster on `pll-periph0-600m` while its PLL changes (the manual's recommendation).
  No OPP/cpufreq in that series.
- Our LAB driver (0035) follows the BSP instead: it changes N live with the PLL's hardware slew
  (PAT0/PAT1/LFM), no reparenting.

Upstream plan (after Andre's series is applied, so the A733 can reuse its update-bit and
safe-start helpers): `allwinner,sun60i-a733-cpu-ccu` in sunxi-ng on the same model (the A733 unit
at 0x08870000 has one 0x1000 page per PLL, `docs` in 0035), then OPP tables with speed bins from
the eFuse via `sun50i-cpufreq-nvmem`. Voltages = regulator gate; sending = rule 4.

Matched by `git patch-id --stable` of every profile patch against every posted revision (#72). The
profile is built from the **v1** postings of Alastair D'Silva's three series (the README on
`t/52-release-profile` calls the PCIe one "v2 1-5/9"; that label is wrong, see below).

| Profile | Item | Revision we carry | Newest on lore (2026-12-06) | Applied? | Recommendation |
|---|---|---|---|---|---|
| 0001-0005 | A733 PCIe + Combo PHY (Alastair D'Silva) | **v1** 1-5/5, [20261125062948.1234677-1](https://lore.kernel.org/r/20261125062948.1234677-1-alastair@d-silva.org) (0002-0004 match v1; 0002/0003 also match v2 ignoring whitespace; 0001/0005 locally adjusted) | [v2 0/9](https://lore.kernel.org/r/20261130052450.177136-1-alastair@d-silva.org) (2026-11-30): rebased on next-20261127 (renamed DWC DBI macros), depends on the standalone PCK-600 DT node, adds board enables. Review: Bjorn Helgaas asks for a binding that allows several Root Ports and driver cleanups (2026-11-30); Philipp Zabel on 2/9 (2026-12-01). A v3 with a changed binding is to be expected | no (not in `pci` next, `phy` next) | Keep v1 for the release (`CONFIG_PCIE_SUNXI` is off). Fix the README label. Re-take at v3 for M5 (#62). |
| 0006-0013 | A733 USB 3.0 (Alastair D'Silva) | **v1** 1, 3-5, 8, 9/11 (0010, 0013 locally adjusted), [20261127073231.1776847-1](https://lore.kernel.org/r/20261127073231.1776847-1-alastair@d-silva.org) | [v2 0/14](https://lore.kernel.org/r/20261130053428.253765-1-alastair@d-silva.org) (2026-11-30): `CLK_MBUS_MSI_LITE2` as a DWC3 "mbus" clock in binding and node, Type-C orientation switching in combophy0, board enables for A7A/A7S/A7Z. Greg Kroah-Hartman (2026-11-30) asked to split it per subsystem; Philipp Zabel review on 6/14. A v3 (split) is to be expected | no (not in `usb-next`, `phy` next, `clk-next`) | Keep v1 for the release; wait for the split v3. |
| 0014-0015, 0017-0018 | A733 USB 2.0 host (Alastair D'Silva) | **v1** 1, 2, 4, 5/6, [20261127100808.2292229-1](https://lore.kernel.org/r/20261127100808.2292229-1-alastair@d-silva.org) | [v2 0/9](https://lore.kernel.org/r/20261130011623.3475209-1-alastair@d-silva.org) (2026-11-30): drops the critical-clock patch, passes `CLK_MBUS_MSI_LITE2` in ehci0/ohci0/ehci1/ohci1, `EHCI_MAX_CLKS` 4 -> 5, board enables. Review by Vinicius Pedrosa on 1/9 and 4/9 (answered 2026-12-01) | no | Keep v1 for the release (works on the board); move to the v2 explicit-clock approach together with 0016 after the release. |
| 0016 | clk: sunxi-ng: a733: Mark mbus-msi-lite2 clock as critical | **v1 3/6 of the USB 2.0 host series**: message-id [`20261127100808.2292229-4-alastair@d-silva.org`](https://lore.kernel.org/r/20261127100808.2292229-4-alastair@d-silva.org) | **dropped in v2** at Daniel Golle's request (replaced by explicit `CLK_MBUS_MSI_LITE2` consumers, see USB 2.0 v2 and USB 3.0 v2) | no; will not be | Release may keep it (tested), but it is a dead end upstream: document it as such in the README and replace it with the explicit clocks after the release. Same pattern as S4 (msi-lite0). |
| 0023-0027 | A523 THS0/1 (Mikhail Kalashnikov) | v6, [20260913145527.18148-1](https://lore.kernel.org/linux-sunxi/20260913145527.18148-1-iuncuim@gmail.com/) | [v7](https://lore.kernel.org/r/cover.1796378254.git.iuncuim@gmail.com) (2026-12-04). **Code identical to v6**: all five patches have the same `patch-id`; the only change is a reworded 1/5 commit message (explains why THS0 and THS1 need separate compatibles). Sashiko AI review on v7 (2026-12-04, no human reply yet) flags `sun55i_a523_ths_calibrate()`: zero check on `caldata[1]` instead of `ft_temp`, a bitfield check, and the high-temperature scale ignored | no (not in `thermal/linux-next`) | No functional change needed for the release. Optionally swap the files to v7 for provenance. Kernel-dev: check whether our A733 calibration (0030) reuses the flagged code path. |
| - | Combo PHY USB 3.0 mode | not carried (we use the LAB Armbian driver, 0032) | Posted as USB 3.0 v1 7/11 and [v2 7/14](https://lore.kernel.org/r/20261130053428.253765-1-alastair@d-silva.org) ("phy: allwinner: sun60i-combophy: Add USB 3.0 PHY mode support"). v2 7/14 **still expects `phy-sun60i-combophy.c` blob `ed7a0d432ae2`**, which is neither PCIe v1 (`d8dc71b4dfc6`) nor v2 (`44fdb3d43849`): it is built on an unpublished driver revision, so it does not apply to any posted PCIe series (same as finding 0008) | no | Keep the LAB driver for the release; wait for PCIe v3 + USB 3.0 v3. Not ours to post (Alastair owns it). |
| - | PCK-600 | DT node not in the profile | Standalone DT node [v2](https://lore.kernel.org/r/20261130005242.3366676-1-alastair@d-silva.org) (2026-11-30; split from the simplefb HDMI series, [v1 2/3](https://lore.kernel.org/r/20261127080649.1982883-3-alastair@d-silva.org)), no replies. The A733 PCK-600 driver support is already in our base (`sun55i-pck600.c`). The "A733 PCK-600 power domain fix" named in the USB 3.0 v2 cover exists only as a `prerequisite-patch-id`; **no posting found** | no | Nothing for the release. |

## stmmac changes upstream since our base (input for #60, DOD-ETH-03)

`git log abcb290978fb..<tree> -- drivers/net/ethernet/stmicro/stmmac/` on `net` `6902a2bb70`, `net-next`
`76c4fde245` and mainline v7.4-rc6. **No commit targets RX throughput under bidirectional load on dwmac4
or the multi-MSI path** besides 686b5f47f8cc (S10). Related ones, none required for the release:

| Commit | Tree | What | Relevance to A733 GMAC (dwmac4 core, `dwmac-sun55i`, multi-MSI) |
|---|---|---|---|
| `686b5f47f8` | mainline v7.4-rc4 | Clear DMA errors for multi-channel interrupts | carried (S10) |
| `ece404eac2` | mainline | drop the rest of the frame when `napi_build_skb()` fails | correctness under memory pressure only; picked up by the next base bump |
| `26219e9402` | mainline | take ownership of saved RX state at poll entry (UAF/double free with budget 1) | correctness; picked up by the next base bump |
| `771beab0f2` | mainline | fix uninitialized `axi_blen` array | not hit: our GMAC0 node sets `snps,blen` (`patches/0004`) |
| `1e38a237ab`, `22fc897834`, `24276dd351` | net-next (2026-11-22, Maxime Chevallier) | dwmac-sun8i: TX/RX flow control split, pause frames when the RX FIFO fills, pause time | `dwmac-sun8i` (EMAC) only, not the A733 GMAC; but the idea (RX FIFO thresholds so the MAC sends pause frames) is a lead for #60: check RFA/RFD/EHFC in the dwmac4 MTL setup vs the BSP |
| `ed3135d088` | net-next | program the FSM timeout timer (dwmac5/xgmac safety) | no effect on throughput |

## `patches-lab/` (outside the default build; in the release only if #52's manifest says so)

| Queue | Content | Upstream state | Reason / record |
|---|---|---|---|
| `patches-lab/wifi-kasan/` | Alastair D'Silva's PCIe + Combo PHY, USB 3.0 and USB 2.0 host series (v1, 2026-11-25/27) with context fixes, plus `0019-LAB-ONLY` DWC3 enable and `LAB-*.diff` (USB3P1 BGR, Armbian combo PHY, DWC3 soft reset) | under review; newer revisions exist (2026-11-30): [PCIe v2](https://lore.kernel.org/r/20261130052450.177136-1-alastair@d-silva.org), [USB 3.0 v2](https://lore.kernel.org/r/20261130053428.253765-1-alastair@d-silva.org), [USB 2.0 v2](https://lore.kernel.org/r/20261130011623.3475209-1-alastair@d-silva.org); see the release profile table above; LAB parts are lab-only | decisions 0005, 0007; finding 0008 |
| `patches-lab/usb-vbus/` | cubie-a7a: enable USB VBUS (ours, upstream format) | local-only (depends on Alastair's USB series) | finding 0009 |
| `patches-lab/watchdog/` | A733 watchdog binding + node (ours) | local-only, not posted | finding 0009 |
| `patches-lab/ths/` | A733 THS (ours) on top of Mikhail Kalashnikov's A523 THS v6 | local-only, not posted | decision 0010; finding 0010 |
| `patches-lab/aic8800/` | out-of-tree AIC8800 driver log-level patch | lab-only (out-of-tree driver) | finding 0012 |

## Wi-Fi: AIC8800 (USB) has no mainline driver (#61)

| Item | State (checked 2026-12-07) | What we do |
|---|---|---|
| Mainline driver, USB | none | prebuilt out-of-tree modules package (`scripts/build-aic8800.sh`, PR #83) |
| RFC "wifi: aic: add AIC8800 SDIO FullMAC driver" (linux-wireless, v2, July 2026) | not merged; SDIO only; firmware licence missing | follow it; if a USB part appears, test on the board and reply with `Tested-by` (needs authorization, decision 0013) |
| Earlier v1 (netdev, Oct 2025) | rejected; maintainers asked for a redesign | none |
| Firmware licence | no licence file of its own; `debian/copyright` says `src/*` GPL-2 (binaries, no source) | already asked in `radxa-pkg/aic8800#109` (SDIO, no reply); our USB comment there: `docs/rascunhos/0002-aic8800-firmware-licence-upstream.md` (not sent). Upstream plan: `#30`, AIC did not answer |

Recheck with the researcher before freezing the release kernel and every base bump.

## Open points

- DOD-UP-01 also asks the table to match the release `manifest.json`; that manifest comes from #52.
  Recheck this table against it when it exists.
- S9 v7 states a newer base (`e100b2aed274`, now the `sunxi/for-next` tip), but it applies on our
  base, so adopting it does not touch `base.conf` (finding 0014). Being adopted in PR #69
  (decision 0014); re-check when it is applied.
- Base bump: v7.4-rc6 or later would drop S1 and S10 (and S2 once pushed). Human gate (`base.conf`).
- Jerome Brunet's GMAC v4 (S7) is still pending; when it lands, S4/`patches/0004` move to Alastair's
  explicit MSI-Lite0 clocks.

## Static checks of the upstream-bound patches (DOD-KERN-05), 2026-12-08

Raw output: `docs/achados/dados-kern05-20261208/`. r6 queue (`7.4.0-rc6-a733bringup-r6+`), `scripts/checkpatch.pl --no-tree --strict` from the r6 tree
(v7.4-rc6) on every patch meant for upstream, and `make CHECK_DTBS=y
allwinner/sun60i-a733-cubie-a7a.dtb` (dtschema in `~/venv-dt`):

| Patch | Ours? | checkpatch --strict |
|---|---|---|
| `patches/0001` pinctrl IRQ banks (S8 1/3 rebased) | rebased | only BAD_SIGN_OFF on `Assisted-by` |
| `patches/0002` AXP318W regulator (S5 5/5) | no (Andre Przywara) | BAD_SIGN_OFF on `Assisted-by`; 19 MACRO_ARG_UNUSED + 4 PARENTHESIS_ALIGNMENT in the author's code |
| `patches/0003` GMAC210 binding (S7 1/5) | rebased | only BAD_SIGN_OFF on `Assisted-by` |
| `patches/0004` A733 GMAC0 node | rebased | only BAD_SIGN_OFF on `Assisted-by` |
| `patches/0005` A7A GMAC0 enable | yes | only BAD_SIGN_OFF on `Assisted-by` |
| profile 0020 A7A USB-A VBUS + EHCI1 | yes | only BAD_SIGN_OFF on `Assisted-by` |
| profile 0021, 0022 A733 watchdog binding + node | yes | only BAD_SIGN_OFF on `Assisted-by` |
| profile 0028-0031 A733 SID + THS (binding, driver, DT) | yes | only BAD_SIGN_OFF on `Assisted-by` |

- BAD_SIGN_OFF: this checkpatch does not know the `Assisted-by:` tag of
  `Documentation/process/coding-assistants.rst` (CI ignores it the same way, decision 0009).
  Otherwise 0 errors, 0 warnings, 0 checks on our own patches.
- dtbs_check: 10 warnings, none from an upstream-bound patch. They come from LAB-only nodes (DWC3 host
  clocks and the Armbian combo PHY of profile 0032, the serdes glue 0019, `allwinner,sun60i-a733-cpupll`
  of 0035, which has no binding) and from `allwinner,sun60i-a733-combophy0` of Alastair D'Silva's PCIe
  v1 (binding not in the tree).

## M7 step 1: upstream state recheck, 2026-12-13

Read-only. Source: **lore.kernel.org through `b4`** (`b4 mbox <msgid>` per thread, plus `b4`'s own
lore search API for subjects containing a733/sun60i/8250_dw/sun55i/thermal/hym8563 etc.). Direct
browser/`curl`/WebFetch access to lore, patchwork and git.kernel.org returns 403, so **no git.kernel.org
tree logs were read**: "applied" below means the maintainer said so in the thread. Our base
is v7.4-rc6 + sunxi/for-next c9700803. Reference lists: `series.txt` and the table above.
Message-ids are the lore links (`https://lore.kernel.org/r/<id>`).

| # | Series | Newest version (date) | Review tags | Applied? | Open items for the author |
|---|---|---|---|---|---|
| S2 | pinctrl A733 auto voltage (Enzo Adriano) | v4 (2026-11-26), still the newest | R-b Alastair D'Silva, Andre Przywara; T-b Vinicius Pedrosa, Norman Herms, Alastair | **Yes, for pinctrl `fixes`**: Linus Walleij "Patch applied for fixes!" 2026-12-05 ([`20261125-a733-pinctrl-v4@gmail.com`](https://lore.kernel.org/r/20261125-a733-pinctrl-v4@gmail.com)); push not verified | none |
| S3 | clk a733 SCP bus clocks (Enzo Adriano) | v2 (2026-11-12), no v3 | none | No | **Blocking objection**: Chen-Yu Tsai (2026-11-18) is "not a fan" of `CLK_IS_CRITICAL` (can never be turned off, would hurt a future remoteproc driver); Andre Przywara (2026-11-17): mainline does not support vendor SCP firmware, commit text wrong; suggested `CLK_IGNORE_UNUSED` or a bootloader-provided DT hint. Enzo (2026-11-19) says it is only for the BSP firmware. Unlikely to be merged as is ([thread](https://lore.kernel.org/r/20261112-a733-fwclk-v2@gmail.com)) |
| S5 | AXP318W v9 (Jerome Brunet; 5/5 Andre Przywara) | v9 (2026-11-27), no v10 | 1-2 A-b Chen-Yu; 3 R-b Chen-Yu, A-b Conor Dooley; 4 R-b Chen-Yu; 5 R-b Chen-Yu, Mark Brown; T-b Alastair, Norman Herms | **Yes**: Lee Jones applied 1-4 (MFD) on 2026-12-08, made immutable branch `ib-mfd-regulator-7.5` (pull request 2026-12-09); Mark Brown applied 5/5 (regulator) on 2026-12-09 ([thread](https://lore.kernel.org/r/20261127-axp318-regulator-v9-0-986b68f3c4a0@baylibre.com)) | none; lands in v7.5 |
| S6 | 8250_dw A733 UART (Vinicius Pedrosa) | driver v2 (2026-10-19); binding split out as v3 (2026-12-01, [msgid](https://lore.kernel.org/r/20261201105034.19895-1-vinicius.eduardo.pedrosa@gmail.com)); **no newer driver revision seen** | binding: A-b Conor Dooley, R-b Andre Przywara; v2 1-4 R-b/T-b Alastair D'Silva | No | Andy Shevchenko / Ilpo Jarvinen / Jiri Slaby review of 1/4, 2/4 (2026-10-20/21) was long; author said next revision carries a divisor fix. **Overlap**: James Hilliard's [`serial: 8250_dw: preserve BUSY-safe fractional divisor programming` v5](https://lore.kernel.org/r/20261204-submit-serial-8250-dw-divisor-v1-v5-1-722389dea6aa@gmail.com) (2026-12-04, R-b Andy Shevchenko) and Rui Wang's `Handle fractional divisor rounding carry` v4 (2026-12-11) touch the same divisor code as Vinicius 1/4-2/4; his H616/A523 UART v12 series (2026-12-11) restructures 8250_dw platform data. Expect rebase work |
| S7 | stmmac A733 GMAC210 net-next (Jerome Brunet) | v3 (2026-09-23); **no v4 yet** (searched through 2026-12-13) | 1/5 R-b Rob Herring | No (not in net-next per thread) | Andrew Lunn's v3 review (Sep) answered by Jerome; Alastair D'Silva (2026-11-26) reports Orange Pi 4 Pro needs external RGMII TX clock (ETCS_EXT_GMII) and RX clock inversion (BIT(4)), says he will do follow-ups on top of v3 |
| S8 | pinctrl IRQ banks (Pablo Mazzini) | **v5 RESEND (2026-12-10)**, rebased on pinctrl `fixes` at Andre's request (v5 earlier the same day) | 1/3 T-b Norman, Alastair, Andre; R-b Alastair, Andre; 2/3 A-b Rob Herring, R-b Alastair/Andre; 3/3 A-b Chen-Yu Tsai, R-b Alastair/Andre | **Yes, for `fixes`**: Linus Walleij 2026-12-11 "This v5 version applied for fixes", also queued 3/3 (DTS) ([thread](https://lore.kernel.org/r/20261210182619.377618-1-pmazzini@gmail.com)) | Sasha Levin (2026-12-13) reports a bad merge in linusw `for-next` (`88af039582e5`, merge of `devel`): `sunxi_irq_base_reg()` adds `IRQ_REGS_OFFSET` twice (IRQ registers 0x200 too high on non-A733 SoCs) and conflict markers left in `allwinner,sun55i-a523-pinctrl.yaml`. Linus's tree issue, not ours, but watch it. Our `patches/0001` is the rebased v4 1/3: **v5 differs (rebased)**, re-diff before the next base bump |
| S9 (ref) | A733 + Cubie A7 DT (Enzo Adriano) | v7 (2026-12-03) | R-b Andre, A-b Rob, T-b Vinicius/Norman/Alastair | **Yes**: Chen-Yu Tsai 2026-12-13 "Applied to sunxi/dt-for-7.5" ([thread](https://lore.kernel.org/r/20261203-a733-cubie-a7s-dt-v7-0@gmail.com)) | none; our base c9700803 already has it |
| PCIe | Alastair D'Silva "A733 (sun60i) PCIe and Combo PHY" | **v2 0/9 (2026-11-30)**, no v3 yet ([msgid](https://lore.kernel.org/r/20261130052450.177136-1-alastair@d-silva.org)) | none | No | Bjorn Helgaas (11-30): Kconfig sort order, use `FIELD_GET()`, binding should allow several Root Ports (Rob Herring 12-07 disagrees: not needed until a second RP exists). Philipp Zabel (12-01) on 2/9. **Jernej Skrabec (12-10): the PHY is a Cadence Torrent, so reuse `phy-cadence-torrent.c` plus a small `allwinner,sun60i-a733-serdes` glue (his `a733-serdes` branch); INTx irqchip driver must be `bool`, drop reset-value register writes.** Alastair (12-11) agreed to rework. A v3 will change binding names/DT nodes, so our `profiles/release/patches/0001-0005` will be obsolete |
| USB3 | Alastair D'Silva "A733 USB 3.0" | **v2 0/14 (2026-11-30)**, no v3 ([msgid](https://lore.kernel.org/r/20261130053428.253765-1-alastair@d-silva.org)) | none | No | Greg KH replied to the cover (11-30); Philipp Zabel (12-01) on 6/14; Vinicius (12-08) on 6/14. Jernej's combophy0 architecture remark applies to 2/14 and 7/14 as well |
| USB2 host | Alastair D'Silva "A733 USB 2.0 host" | **v3 0/8 (2026-12-13)** ([msgid](https://lore.kernel.org/r/20261213013127.3204917-1-alastair@d-silva.org)) | none yet | No | new, only bot review so far; includes `cubie-a7a: Enable USB 2.0 host` (6/8) |

### New series since 2026-12-06 that matter to us

| Series | Date | State | Overlap with our local work |
|---|---|---|---|
| Vinicius Pedrosa `phy: sun4i-usb: A733 USB PHY binding and OTG bus clock` v3 (12-09) and **v4 (2026-12-10)**, [msgid](https://lore.kernel.org/r/20261210112557.36960-1-vinicius.eduardo.pedrosa@gmail.com) | 2026-12-10 | 2/3 `clear SIDDQ before the PHY reset on A733` has R-b Manivannan Sadhasivam and Alastair, 3/3 holds the OTG bus clock for PHY0; Alastair T-b on the series 2026-12-13 (Orange Pi 4 Pro, 15 ehci1/ohci1 rebind cycles OK, no `clk_ignore_unused`); sashiko: missing readback flush, duplicated `REG_HCI_PHY_CTL` clear (Low). Not applied yet | **Direct overlap with the USB2 PHY reset order** (finding 0020/0021, profile `0040`/`0041` `dwc3.lab_u2rst`, Armbian patch 0213). Upstream does it in the PHY driver, not in DWC3. Candidate to replace our LAB-only pokes: test it and send Tested-by |
| Nguyen Minh Tien `dt-bindings: watchdog: sunxi: add Allwinner A733 compatible string` | 2026-11-29 | **Applied** by Guenter Roeck (watchdog) 2026-12-08, A-b Rob Herring ([msgid](https://lore.kernel.org/r/20261129162118.4157045-1-tien.nguyenminh@embeddedlinux.blog)) | **Duplicate of our profile `0021`** (watchdog binding); `0022` (node) is still ours |
| Nguyen Minh Tien `dt-bindings: nvmem: SID: Add binding for A733 SID controller` | 2026-11-29 | **Applied** by Srinivas Kandagatla 2026-12-01 (in his "nvmem patches for v7.5") ([msgid](https://lore.kernel.org/r/20261129162136.4157306-1-tien.nguyenminh@embeddedlinux.blog)) | **Duplicate of our profile `0028`** (SID binding); SID DT node (our `0031`) not posted by anyone |
| Mikhail Kalashnikov A523 THS0/1 v7 | 2026-12-04 | under review (see profile table row `0023-0027`) | Our A733 THS `0029-0031` build on it; **no A733 THS series from anyone** found (subject searches thermal/ths + a733/sun60i) |
| Alastair D'Silva `dwmac-sun55i: Enable Orange Pi 4 Pro GMAC0 Ethernet` v2 0/7 ([msgid](https://lore.kernel.org/r/20261130013002.3513695-1-alastair@d-silva.org)) | 2026-11-30 | Rob Herring reviewed 1/7 and 2/7 (12-07), Willem de Bruijn commented on cover (12-08), Daniel Golle on 7/7 (12-09); no tags | **Overlaps our `patches/0004` (GMAC0 node, his 6/7) and replaces S4 by explicit MSI-Lite0 clocks (2/7, 5/7)**. He builds on Jerome's v3, so both wait for Jerome's v4. No Cubie A7A GMAC DT node posted by anyone |
| Alastair D'Silva `sunxi: dram: a733: ... LPDDR5 ARC PMU firmware` v2 | 2026-12-13 | U-Boot, new | none for the kernel; relevant to U-Boot M-tasks only |
| Vinicius Pedrosa "A733 CPU CCU: one clock per CPU domain?" (RFC question) | 2026-12-05 | discussion | Related to our LAB-only `0035` CPU PLL; no patch |
| Enzo's A733 CCU/clk driver | in sunxi tree | `sunxi/clk-for-7.5` already has `ccu-sun60i-a733*.c` (lkp sparse reports 2026-12-03) | already in our base |

Not found on lore (subject search, 2026-12-01..13): any RTC (`rtc` + a733) or HYM8563 series for
the A733, any A733 THS series, any Cubie A7A Ethernet (GMAC0) DT node series, any A733 DMA v3.
So **HYM8563 rtc0 and GMAC0 on the A7A are still ours**; A733 THS/SID **driver and DT** are still
ours, but the SID and watchdog **bindings** are already taken by others.

### Notes and suggestions (not facts)

- Drop-candidates once the base moves past the merge of these (v7.5-rc1): S2, S5 (all five), S8
  and our `patches/0001`, S9 (already in base), profile `0021` and `0028` (bindings already applied
  elsewhere; the driver/DT parts of 0022/0030/0031 stay).
- S3 is unlikely to be merged as posted; if we keep depending on it, we carry it as a local patch
  and should not count on upstream.
- Alastair's PCIe/USB3 combophy will be redone around `phy-cadence-torrent`; do not invest in
  polishing our copy of v1/v2 PHY patches.
- Possible Tested-by contribution (human gate, nothing sent): Vinicius's USB PHY v4 (SIDDQ before reset),
  if the Lab confirms it removes the 180 ms xhci HCRST on the Cubie A7A without `dwc3.lab_u2rst`.
  **Superseded by M7 step 2 below**: v4 acts on the sun4i-usb PHY, not on the DWC3 U2P0 PHY of
  the xhci HCRST, so it does not replace `0040`/`0041`.
- Not verified here: tree contents on git.kernel.org (403), and whether S2/S8 reached the `fixes` branch
  push itself.

## M7 step 2: sun4i-usb v4 on the Cubie A7A, 2026-12-14 (finding 0028, PR #178)

Vinicius Pedrosa's `phy: sun4i-usb: A733 USB PHY binding and OTG bus clock` v4
([msgid](https://lore.kernel.org/r/20261210112557.36960-1-vinicius.eduardo.pedrosa@gmail.com)) is
carried as `series.txt` item 11 in r12 (r11 + v4, instead of profile `0014`/`0017`).

| Item | Result |
|---|---|
| Regression | none: EHCI1 at 480M with 0 enumeration errors and no OHCI1 fallback on every run |
| Failure fixed by 2/3 (USB1 device falling back to OHCI, -62) | **not reproduced** with the old order (LAB switch `lab_siddq_late`): 56/56 warm reboots and 200/200 rebind cycles from SIDDQ = 1, vs v4 60/60 and 200/200 |
| Control validity | the vendor U-Boot `usb start` clears SIDDQ; valid runs boot with `boot_targets mmc0` (no USB in U-Boot) and read `HCI_PHY_CTL = 0x34818` (SIDDQ = 1) at `phy_init` |
| Not covered | 3/3 (PHY0 OTG bus clock: EHCI0/OHCI0 disabled on the A7A), cold boots, Wi-Fi as the USB1 device |
| LAB `0040`/`0041` (`dwc3.lab_u2rst`) | unchanged: they act on the DWC3 U2P0 PHY (`0x06b00000`), v4 on sun4i-usb (`0x04100400`) |
| Upstream action | **none sent**. Human decision (2026-12-14): no Tested-by without reproducing the failure; draft 0004 stays unsent. Alastair D'Silva already gave a Tested-by on 2026-12-13 |

## M7 step 5 (part): USB 2.0 host v3 on the Cubie A7A, 2026-12-14 (finding 0029, #181)

Alastair D'Silva's "Add Allwinner A733 USB 2.0 host support" v3
([msgid](https://lore.kernel.org/r/20261213013127.3204917-1-alastair@d-silva.org)), patches 1-4
and 6/8, carried as `series.txt` item 12 in r13 instead of profile 0015/0016/0018/0020.

| Item | Result |
|---|---|
| 6/8 (A7A enable) on hardware | first boot on an A7A: EHCI1 at 480M, 0 enumeration errors, no `clk_ignore_unused`, 3/3 boots, 150/150 rebind cycles (r12 v1 control: same) |
| Clock and VBUS ownership | with EHCI1/OHCI1 unbound `mbus-msi-lite2` drops to 0 and `usb1-vbus`/PL2 switch off; back on rebind (v1 kept the clock critical) |
| Schematic | PL2 matches V1.10 p. 14 (finding 0009) |
| Our profile 0020 (human SoB, never posted) | **drop** in favour of 6/8 (DOD-UP2-03); its PM5 part stays LAB 0042 |
| Upstream action | Tested-by **sent** 2026-12-14 with the human's authorization ([lore](https://lore.kernel.org/r/20261214212513.6929-1-paulojjj@gmail.com)), draft 0005 |

## USB 2.0 host v4, 2026-12-23 (#181): boots, USB 2.0 data path not tested, not adopted

v4 ([msgid](https://lore.kernel.org/r/20261220223254.3478569-1-alastair@d-silva.org), 2026-12-21) is
`series.txt` item 13, patches 1-4 and 6/8. `b4 am -c` (2026-12-23): no newer revision.

| Item | Result |
|---|---|
| v3 -> v4 | EHCI/OHCI nodes and bindings drop `CLK_AHB_USB_SYS` and `CLK_MBUS_MSI_LITE2` and use `power-domains = <&msi_lite2>`; `EHCI_MAX_CLKS` stays 4; 5/8 to 8/8 (board patches, A7A included) unchanged; the author dropped the v3 tags, ours included |
| New prerequisite | "Allwinner A733 AHB clock hierarchy and MSI-Lite MBUS power domains" v1 ([msgid](https://lore.kernel.org/r/20261220222937.3460442-1-alastair@d-silva.org)), item 12. The Orange Pi 4 Pro DTS prerequisite is only needed by 5/8 (not taken); Vinicius Pedrosa's USB PHY v4 (item 11) is unchanged |
| Base | posted on next-20261218; applies on our base (`base.conf` unchanged) |
| Conflicts | S4 (`msi-lite0` critical, item 4) against prerequisite 1/4: carried rebased as `patches/0001`. Context refresh of `patches/0004`, profile 0005 and 0013 |
| `dtbs_check` W=1, A7A DTB, release profile | the same 11 warnings with v3 and v4, all from LAB nodes |
| Board, v4 `7.4.0-a733bringup-usb2v4+` (branch commit 75164e9) against v3 `trixie-rc4` | 2/2 software reboots; Ethernet 938-939 Mbit/s both ways (v3: 939; idle VM); Wi-Fi RX 180-203, TX 267-284 Mbit/s (v3: 195-212, 268-286; 3 runs of 15 s each). A first Ethernet run with the VM loaded gave TX 914-924. No new kernel warning |
| MSI-Lite2 domain | on with EHCI1/OHCI1 bound; 1 unbind/rebind cycle: `mbus-msi-lite2` 1 -> 0 -> 1, `usb1-vbus` off and on, Wi-Fi (DWC3) stayed up |
| Not tested | **no USB 2.0 device was on EHCI1/OHCI1** (the lower USB-A held a USB 3.0 stick, which enumerates on the DWC3), so no enumeration and no DMA through MSI-Lite2; no cold boot |
| Decision (human, 2026-12-23) | keep v3 on `main` and wait for v5; no Tested-by for v4. Data: `docs/achados/dados-usb2v4-20261223/` |
| Announced | v5 goes back to the generic EHCI/OHCI bindings and drops the driver patches; Andre Przywara asked to wait for the next -rc1 (v7.5-rc1). The prerequisite also gets a new revision |
| Tags | `b4` copies our v3 Tested-by onto v4 3/8 and 6/8 in the local tree. It is not a v4 test |

The GMAC0 node (`patches/0004`) could now use `power-domains = <&msi_lite0>` instead of S4. Not done
here: it changes Ethernet and needs a board test.

## M7 step 6: duplicate search for our local-only patches, 2026-12-14 (#184)

Source: lore.kernel.org full-text search through b4's search API (`get_pi_search_results`, queries
on subjects and bodies with a733/sun60i + thermal/ths/sid/efuse/rtc/wdt/watchdog/hym8563/rtc0), plus
`b4 am` of the matching threads. git.kernel.org tree logs are still not reachable (403); "applied"
means the maintainer said so in the thread. Recommendations for DOD-UP2-03; the human decides.

| Our patch | Existing upstream work | Recommendation |
|---|---|---|
| profile 0028 SID binding | Nguyen Minh Tien, [msgid](https://lore.kernel.org/r/20261129162136.4157306-1-tien.nguyenminh@embeddedlinux.blog), **applied** by Srinivas Kandagatla 2026-12-01 (nvmem for v7.5). Byte-identical to ours (same blob `f67470b8a..52de91285`) | **drop** when the base has it; no posting |
| profile 0021 watchdog binding | Nguyen Minh Tien, [msgid](https://lore.kernel.org/r/20261129162118.4157045-1-tien.nguyenminh@embeddedlinux.blog), **applied** by Guenter Roeck 2026-12-08. Same lines as ours (context differs only) | **drop** when the base has it |
| profile 0022 watchdog DT node | none found (no a733/sun60i wdt DT posting) | **send** (small; compatible `sun60i-a733-wdt` + `sun55i-a523-wdt` matches the applied binding); **sent** 2026-12-14 with the human's authorization ([lore](https://lore.kernel.org/r/20261214221138.17409-1-paulojjj@gmail.com), #186) |
| SID DT node (part of profile 0031) | none found; the driver needs no change (A64 fallback compatible, already in `sunxi_sid.c`) | **send**, with or before THS |
| profile 0029-0031 A733 THS binding/driver/DT | none found (no A733 THS posting by anyone) | **hold** until Mikhail Kalashnikov's A523 THS v7 (which ours builds on) is applied; then send |
| profile 0037 HYM8563 as `rtc0` | none found. The A733 internal RTC (sun6i-rtc) is upstream since the 7.3 cycle (Jerome Brunet v7, applied by Chen-Yu Tsai 2026-07-24); Andre Przywara's A7A board DT (in our base) has the HYM8563 node without a label or rtc alias | **send** as a small board patch (label + `rtc0 = &hym8563; rtc1 = &rtc;`), after asking whether the board maintainers want the battery-backed RTC as `rtc0` |

