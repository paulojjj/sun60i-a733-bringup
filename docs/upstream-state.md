# Upstream state of the kernel patches (DOD-UP-01)

Issue #56. Checked on 2026-12-06 against lore.kernel.org (`b4 am` / `b4 mbox` of each thread, plus a
subject search on lore) and git.kernel.org (`torvalds/linux` and `next/linux-next` log search).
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
| S1 | pinctrl: sunxi: a733: do not switch the mux to read IRQ lines | Vinicius Pedrosa | v1 (2026-11-10) | v1 | **mainline** (`a256b8c8083e`, applied for fixes by Linus Walleij on 2026-11-25; not in our base) | [lore](https://lore.kernel.org/r/20261110130157.112155-1-vinicius.eduardo.pedrosa@gmail.com) | Drop from `series.txt` once the base contains `a256b8c8083e`. |
| S2 | pinctrl: sunxi: use automatic voltage detection on A733 | Enzo Adriano | v4 (2026-11-26) | v4 (Reviewed-by Andre Przywara, Alastair D'Silva; replies until 2026-12-05) | under review | [lore](https://lore.kernel.org/r/20261125-a733-pinctrl-v4@gmail.com) | Nothing; follow the thread. |
| S3 | clk: sunxi-ng: a733: Keep SCP firmware bus clocks enabled | Enzo Adriano | v2 (2026-11-12) | v2 (discussion with Chen-Yu Tsai, last reply 2026-11-19) | under review | [lore](https://lore.kernel.org/r/20261112-a733-fwclk-v2@gmail.com) | Nothing; follow the thread. |
| S4 | clk: sunxi-ng: a733: Mark msi-lite0 clocks as critical | Alastair D'Silva | v1 (2026-11-26) | v1; the author replaced it with explicit MSI-Lite0 clocks in the GMAC binding/driver/DT (series "dwmac-sun55i: Enable Orange Pi 4 Pro GMAC0 Ethernet" v2, 2026-11-30, patches 2, 5, 6) | **superseded** (still in our build) | [v1](https://lore.kernel.org/r/20261126071251.2671198-1-alastair@d-silva.org), [replacement](https://lore.kernel.org/r/20261130013002.3513695-1-alastair@d-silva.org) | Kernel-dev: when the GMAC series is updated, move to the explicit-clock approach and drop S4 (would also change `patches/0004`). |
| S5 | regulator: Add X-Powers AXP318W PMIC support, patches 1-4 | Jerome Brunet (5/5 by Andre Przywara) | v9 (2026-11-27) | v9 (Tested-by Alastair D'Silva, Norman Herms) | under review | [lore](https://lore.kernel.org/r/20261127-axp318-regulator-v9-0-986b68f3c4a0@baylibre.com) | Nothing; 5/5 carried as `patches/0002`. |
| S6 | serial: 8250_dw: Allwinner A733 UART support | Vinicius Pedrosa | v2 (2026-10-19) | driver patches v2; the binding was split out as a standalone v3 (2026-12-01) | under review | [v2](https://lore.kernel.org/r/cover.1792439398.git.vinicius.eduardo.pedrosa@gmail.com), [binding v3](https://lore.kernel.org/r/20261201105034.19895-1-vinicius.eduardo.pedrosa@gmail.com) | Kernel-dev (#51): the DT v7 lists the binding v3 as a schema prerequisite; check whether to take it. |
| S7 | net: stmmac: Add support for Allwinner A733 GMAC210, patches 2-5 | Jerome Brunet | net-next v3 (2026-09-23) | v3; no v4 yet (author said he will resend; last reply 2026-11-27). Alastair D'Silva's v2 0/7 (2026-11-30) is built on top of it | under review | [lore](https://lore.kernel.org/r/20260923-allwinner-a733-gmac-support-v3-0-15735155a789@baylibre.com) | Replace with the new revision when it is posted. |
| S8 | pinctrl: sunxi: number the IRQ banks from the first one that has IRQs, patches 2-3 | Pablo Mazzini | v3 RESEND (2026-11-24), pinned `-v 3` | **v4** (2026-12-03, replies until 2026-12-06) | under review | [v3](https://lore.kernel.org/r/20261124215048.42074-1-pmazzini@gmail.com), [v4](https://lore.kernel.org/r/20261203024338.13729-1-pmazzini@gmail.com) | Evaluate v4 in #51 (rebase `patches/0001`). |
| S9 | arm64: dts: allwinner: add A733 and Radxa Cubie A7 support (A7A board file by Andre Przywara as 5/5) | Enzo Adriano | v7 (2026-12-03), pinned `-v 7` (decision 0014) | **v7** (2026-12-03): declares a newer base, sunxi/for-next `e100b2aed274`, and lists AXP318W v9 3/5, IRQ banks v4 2/3 and UART binding v3 as schema prerequisites | under review | [v6](https://lore.kernel.org/r/20261126-a733-cubie-a7s-dt-v6-0@gmail.com), [v7](https://lore.kernel.org/r/20261203-a733-cubie-a7s-dt-v7-0@gmail.com) | Adopted v7 in #51 (applies on our base, no `base.conf` change). Checked 2026-12-07: no v8, not in sunxi/for-next yet. |
| P0001 | pinctrl: sunxi: dt: number the IRQ banks from the first one that has IRQs | Pablo Mazzini (rebased by us) | S8 v3 1/3, rebased over S1+S2 | v4 1/3 | under review (as S8) | [v3 1/3](https://patch.msgid.link/20261124215048.42074-2-pmazzini@gmail.com) | Rebase on v4 in #51; drop when S8 applies cleanly. |
| P0002 | regulator: axp20x: add support for the AXP318W | Andre Przywara | S5 v9 5/5, rebased (one context line) | v9 | under review (as S5) | [v9 5/5](https://patch.msgid.link/20261127-axp318-regulator-v9-5-986b68f3c4a0@baylibre.com) | Drop when S5 applies cleanly to our base. |
| P0003 | dt-bindings: net: sun8i-emac: Add A733 GMAC210 compatible | Jerome Brunet | S7 v3 1/5, rebased (one context line) | v3 | under review (as S7) | [v3 1/5](https://patch.msgid.link/20260923-allwinner-a733-gmac-support-v3-1-15735155a789@baylibre.com) | Drop when S7 is updated. |
| P0004 | arm64: dts: allwinner: a733: add GMAC0 Ethernet controller | ours (from Jerome Brunet's DT example) | local | — (Alastair D'Silva's v2 6/7 adds a GMAC0 node for the Orange Pi 4 Pro) | **local-only**: depends on S7 and S9; overlaps Alastair's 6/7 | [example](https://github.com/jbrun3t/linux/commit/aa6f3a5ce4cd6e09ff9be1828915bfe8e87c57df) | Upstream (human gate, decision 0013): once S7/S9 settle, align with Alastair's node (offer `Tested-by` on Cubie A7A, or post ours). |
| P0005 | arm64: dts: allwinner: cubie-a7a: enable GMAC0 Ethernet | ours | local | — | **local-only**: depends on P0004 and S9; Ethernet validated in finding 0012 | — | Upstream (human gate): post after P0004/S9, citing finding 0012. |
| P0006 | LAB-ONLY: cubie-a7a: keep eldo1 at 1.075 V | ours | local | — (S9 v7 changed the ELDO1 range) | **lab-only** (decision 0004; test of 0.9 V in decision 0006) | — | Kernel-dev (#51): recheck against the v7 ELDO1 range. Never upstream. |
| S10 | net: stmmac: Clear DMA errors for multi-channel interrupts (v3) | Maxime Chevallier | applied in `net` 2026-11-18 as 686b5f47f8cc | — | **in net** (not in our base; due in v7.4-rc) | [lore](https://lore.kernel.org/netdev/20261113103236.2184751-1-maxime.chevallier@bootlin.com/) | Carried as `series.txt` item 10 (v3 posting); drop when the base contains 686b5f47f8cc. Our own `[PATCH net]` ([lore](https://lore.kernel.org/r/20261206201447.29596-1-paulojjj@gmail.com)) duplicated it and was withdrawn (reply `<20261206220504.26029-1-paulojjj@gmail.com>`), issue #67. Finding 0012. |

Not in mainline nor in `linux-next` (git.kernel.org log search, 2026-12-06): S2-S9 and P0001-P0006. S10 is in `net` (686b5f47f8cc, 2026-11-18), not yet in mainline.
Only S1 is merged.

## `patches-lab/` (outside the default build; in the release only if #52's manifest says so)

| Queue | Content | Upstream state | Reason / record |
|---|---|---|---|
| `patches-lab/wifi-kasan/` | Alastair D'Silva's PCIe + Combo PHY, USB 3.0 and USB 2.0 host series (v1, 2026-11-25/27) with context fixes, plus `0019-LAB-ONLY` DWC3 enable and `LAB-*.diff` (USB3P1 BGR, Armbian combo PHY, DWC3 soft reset) | under review; newer revisions exist: [PCIe v2](https://lore.kernel.org/r/20261130052450.177136-1-alastair@d-silva.org), [USB 2.0 v2](https://lore.kernel.org/r/20261130011623.3475209-1-alastair@d-silva.org) (2026-11-30); LAB parts are lab-only | decisions 0005, 0007; finding 0008 |
| `patches-lab/usb-vbus/` | cubie-a7a: enable USB VBUS (ours, upstream format) | local-only (depends on Alastair's USB series) | finding 0009 |
| `patches-lab/watchdog/` | A733 watchdog binding + node (ours) | local-only, not posted | finding 0009 |
| `patches-lab/ths/` | A733 THS (ours) on top of Mikhail Kalashnikov's A523 THS v6 | local-only, not posted | decision 0010; finding 0010 |
| `patches-lab/aic8800/` | out-of-tree AIC8800 driver log-level patch | lab-only (out-of-tree driver) | finding 0012 |

## Open points

- DOD-UP-01 also asks the table to match the release `manifest.json`; that manifest comes from #52.
  Recheck this table against it when it exists.
- S8 v4 and S9 v7 are evaluated in #51. S9 v7 states a newer base (`e100b2aed274`), so adopting it
  touches `base.conf` (human gate).
