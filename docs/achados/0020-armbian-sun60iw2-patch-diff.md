# 0020 — Our patch queue vs Armbian `sun60iw2-7.3` (M6 step 1, DOD-ARM-02)

Date: 2026-12-09. Role: researcher. Desk work only: nothing was built or booted for this finding.

## What was compared

| Side | Source read | Version |
|---|---|---|
| Ours | `base.conf` (v7.4-rc6 + `vendor/sunxi-for-next`), `series.txt` (10 external series), `patches/0001-0006`, `profiles/release/patches/0001-0037` | repository `origin/main` 98d2453 |
| Armbian | [`patch/kernel/archive/sun60iw2-7.3/`](https://github.com/armbian/build/tree/41ca6b3486aed8f8bb78b5e738e376eb46cf623a/patch/kernel/archive/sun60iw2-7.3) (229 patches, 0001-0229), [`config/boards/radxa-cubie-a7a.csc`](https://github.com/armbian/build/blob/41ca6b3486aed8f8bb78b5e738e376eb46cf623a/config/boards/radxa-cubie-a7a.csc), [`config/sources/families/sun60iw2.conf`](https://github.com/armbian/build/blob/41ca6b3486aed8f8bb78b5e738e376eb46cf623a/config/sources/families/sun60iw2.conf) | armbian/build `main` **41ca6b3486aed8f8bb78b5e738e376eb46cf623a** (2026-12-09T09:22Z) |

The whole patch directory came in one squash commit, a7756ef4680f "Add Radxa Cubie A7A (sun60i-a733)
(#11572)", merged 2026-12-07. Decision 0021 counted "about 90" patches; there are 229 (0090-0211 and
0219-0228 are display/HDMI/GPU/DE33 work, out of our scope).

## Facts (with links)

### The two trees are different lineages

- Armbian `edge` = **mainline 7.3** (`KERNEL_MAJOR_MINOR="7.3"`, `KERNELPATCHDIR="archive/sun60iw2-7.3"`;
  PR #11778 reports `7.3.8`) + Jernej Skrabec's A733 tree + older revisions of the series we take from
  the lists. Boot chain: mainline U-Boot `v2026.07` SPL + TF-A from `jernejsk/arm-trusted-firmware`
  branch `a733` (`sun60iw2.conf`, `edge` case). No vendor boot0/SCP firmware in the `edge` chain.
- Ours = v7.4-rc6 + the newest list revisions (Enzo DT v7, AXP318W v9, GMAC v3, IRQ banks v4) +
  Alastair D'Silva's PCIe/USB series + our own patches.
- Series versions on each side:

| Series | Armbian | Ours |
|---|---|---|
| A733 CCU (Junhui Liu) | 0001-0008 (2026-07-11) | in base (mainline v7.4) |
| A733 pinctrl (Andre Przywara) | 0012-0019 (2025-08-21) | in base |
| A733 DT (Enzo Adriano) | 0009-0011 (2026-06-13, early version) + Jernej's DT 0020-0024, 0042-0045 | S9 **v7** (2026-12-03) |
| AXP318W (Jerome Brunet / Andre Przywara) | 0033-0037 = **v6** (2026-08-12) | S5 **v9** (2026-11-27) + `patches/0002` |
| GMAC210 (Jerome Brunet) | 0038-0039 = **v1** (2026-07-31) | S7 **v3** (2026-09-23) + `patches/0003` |
| EINT bank indexing | 0026, Enzo Adriano (2026-07-04) | S8 Pablo Mazzini **v4** (2026-12-03) + `patches/0001` |
| A733 DMA (Yuanshen Cao) | 0028-0032 (2026-08-26) | in base (`sun60i_a733_dma_cfg` present) |
| Combo PHY / PCIe | Jernej 0057-0064 (`phy-sun60i-a733-combophy.c`, `pcie-sun60i-a733.c`) | Alastair D'Silva (`phy-sun60i-combophy.c`, `pcie-sunxi.c`), release 0001-0005 |
| USB | Jernej 0046-0056 (`dwc3-of-simple`, `phy-sun4i-usb`) + Juan Sanchez 0212-0215 + Alastair 0225 | Alastair release 0006-0018 (`dwc3-generic-plat`, `phy-sun60i-u2phy`, `phy-sun4i-usb`) + LAB 0032 |
| CPU DVFS | Jernej 0069-0075 (CPU CCU driver, `sun50i-cpufreq-nvmem` speed bins) | LAB 0035/0036 |
| THS | Jernej 0086-0089 (own A733 code in `sun8i_thermal.c`) | Mikhail Kalashnikov A523 THS v6 (release 0023-0027) + ours (0028-0031) |

### One-to-one table: our queue -> Armbian

Legend: **equivalent** = Armbian has a patch with the same effect (file named); **superseded** =
Armbian's version is more complete than ours; **missing** = not in Armbian; **LAB-only** = not for
Armbian; **N/A** = does not apply to Armbian's tree or boot chain.

| Ours | What | Armbian | Status |
|---|---|---|---|
| series 1 (commented, in v7.4-rc6 as a256b8c8083e) | pinctrl a733: do not switch the mux to read IRQ lines | **none**: 0019 and 0040 keep `.irq_read_needs_mux = true`; the A7A DTS (0045) uses `cd-gpios = <&pio 5 6 ...>` (PF6) | **missing** (candidate C2) |
| series 2 | pinctrl: automatic voltage detection on A733 (POW_MOD_SEL 2-bit fields), v4 | 0040 "fix the GPIO withstand voltage encoding" (Jernej): same root cause, fixes it with explicit 3.3/1.8 V thresholds instead of auto-detect | equivalent (different approach) |
| series 3 | clk a733: keep SCP firmware bus clocks (bus-r-riscv, bus-r-msgbox) | 0003 leaves them at flags 0 | N/A for `edge` (no vendor SCP firmware in its boot chain) |
| series 4 | clk a733: mark msi-lite0 critical | 0041 marks bus-msi-lite0/1/2 and the MBUS/AHB MSI-Lite gates critical | superseded |
| series 5 + `patches/0002` | AXP318W mfd + regulator v9 | 0033-0037, v6. The regulator code differs only in a comment and a register macro name (`AXP318_DCDC_CONTROL1` vs `AXP318_DCDC_MODE_CTRL1`, both 0x1b) | equivalent (older revision) |
| series 6 | serial: 8250_dw: A733 UART support v2 | **none**: 0043 uses plain `"snps,dw-apb-uart"` | **missing** (candidate C3) |
| series 7 + `patches/0003` | GMAC210 driver + binding, v3 | 0038/0039, v1 | equivalent (older revision; see the delay ABI note below) |
| series 8 + `patches/0001` | pinctrl: number the IRQ banks from the first one with IRQs | 0026 (Enzo, "fix EINT bank indexing for SoCs with empty leading banks"): same bug (empty bank A, PK off the end) | equivalent |
| series 9 | A733 dtsi + Cubie A7A/A7S/A7Z DTS v7 | 0009-0011, 0020-0024, 0042-0045, 0055-0056, 0063-0064, 0074-0077, 0088-0089 | equivalent (different lineage) |
| series 10 (commented, in v7.4-rc4 as 686b5f47f8cc) | net: stmmac: clear DMA errors for multi-channel interrupts | **none**; not in stable **v7.3.8** and not in stable-queue `queue-7.3` (stable-queue ac7ae99, 2026-12-08) | **missing** (candidate C1) |
| `patches/0004` | A733 GMAC0 node (dtsi) | 0044 "add MMC1, MMC2 and GMAC0" | equivalent |
| `patches/0005` | Cubie A7A GMAC0 enable, `rgmii-id`, TX 2160 / RX 1800 ps, EEE broken | 0045 (`rgmii`, TX 1200 / RX 1000 ps) + 0208 (`eee-broken-100tx/1000t`) | equivalent: same register values (see below) |
| `patches/0006` | LAB-ONLY: eldo1 fixed at 1.075 V | 0045: eldo1 0.90-1.10 V, always-on, no consumer | LAB-only (human decision 0019) |
| release 0001-0005 | Alastair: combo PHY + PCIe host + DT | Jernej 0057-0064 (own combo PHY and PCIe glue) | parallel implementation; neither upstream |
| release 0006-0013 | Alastair: U2 PHY, USB2 bus/sys clocks, DWC3 glue, W1C quirk, USB3 DT | Jernej 0046-0055 + Juan 0212-0215 + 0225 (the same W1C quirk by Alastair, here also in `dwc3/host.c` and the dtsi) | parallel implementation; W1C quirk equivalent |
| release 0014-0015, 0017-0018 | sun4i-usb A733 + EHCI/OHCI bindings + USB2 host nodes | 0050-0052, 0055 | equivalent |
| release 0016 | clk a733: mbus-msi-lite2 critical | 0041 | superseded |
| release 0019 | LAB-ONLY: serdes label fix between the two Alastair series | — | LAB-only (glue between our two series) |
| release 0020 | Cubie A7A: PL2/PM5 USB-A VBUS switches, EHCI1/OHCI1 | 0212 (fixed regulators on PM5 and PL2) + 0056 | equivalent |
| release 0021/0022 | A733 watchdog binding + node | 0076/0077 (same address, SPI 106, hosc/losc) | equivalent |
| release 0023-0027 | A523 THS0/1 (Mikhail Kalashnikov) | not needed: Armbian's A733 THS (0087) does not build on it | N/A |
| release 0028-0031 | A733 SID + THS binding, driver, DT, zones | 0071, 0086-0089. Same eFuse cell (0x44, 12 bytes), same IRQ (SPI 39), same conversion constants, GPADC clock in both. **Sensor 0/3 mapping is opposite** (below) | equivalent except the mapping (candidate C4) |
| release 0032 | LAB-ONLY: DWC3 host + PM0/PM1 Wi-Fi enables + PR 10712 Cadence combo PHY + `lab_bgr`/`lab_softrst` | Wi-Fi enables: 0056 (PM0 `wifi-3v3`, PM1 `wifi-en`). USB3 pipe: 0214/0215 (Jernej's combo PHY with USB3 mode). Soft reset and SerDes BGR: 0213 (`snps,phy-soft-reset-after-csftrst`, UTMI/PIPE muxes as CCU clocks) | superseded by cleaner code (see USB below) |
| release 0033 | LAB-ONLY: `dev_err_probe()` in the PR 10712 combo PHY | driver not used by Armbian | N/A |
| release 0034 | LAB-ONLY: restore the `reg_dcdc1` label | — | LAB-only |
| release 0035/0036 | LAB-ONLY: CPU PLL clocks, OPPs, CPU cooling | 0069-0075 + 0089 | superseded (below) |
| release 0037 | LAB-ONLY: HYM8563 as `rtc0` | 0045 adds the HYM8563 (`rtc@51`) and the SoC RTC is enabled; no `rtc0`/`rtc1` alias anywhere in the 229 patches | **missing** (candidate C5) |

### Armbian patches touching A733 / Cubie A7A that we lack

| Armbian | What | Relevance to us |
|---|---|---|
| 0021 | pinctrl: keep the new disabled-mux value for both new layouts | check whether v7.4-rc6 already has it (kernel-dev) |
| 0025 | clk a733: `ahb-cpus` critical | already critical in our base CCU (`ccu-sun60i-a733.c`, gate 0x5c0 bit 28) |
| 0046/0047 | clk a733: `ahb-usb-sys` critical; USB reference clocks have a gate | `ahb-usb-sys` already critical in our base; 0047 covered (issue #155 note, r7) |
| 0048/0049, 0057/0058 | SerDes subsystem CCU (USB3/PCIe gates, resets, muxes) | we have no SerDes CCU; Alastair's drivers and our `lab_bgr` poke registers directly |
| 0065-0068, 0201-0211 | GPU (BXM-4-64) | out of scope (SPEC) |
| 0069-0075 | CPU clock controller, cpufreq speed bins, OPPs, DSU parked at 780 MHz, `regulator-ramp-delay = <250>` on dcdc3/dcdc5 | replaces our LAB 0035/0036 (below) |
| 0078-0085 | sunxi-mmc: A523 clock phases, delay-chain tuning, DDR50, A733 falls back to the A523 compatible | we run without; check mmc speed modes on our side |
| 0172-0199, 0226-0228 | display / HDMI | out of scope |
| 0200 | Cubie A7A: LEDs off by default | cosmetic |
| 0213 | DWC3 USB2 hub bring-up: PHYSOFTRST after CSFTRST, U2P0 ISCR, SRAM 0x168 calibration, UTMI mux as a clock | lead for issue #155 (below) |
| 0214/0215 | combo PHY USB 3.1 mode, DWC3 at `super-speed-plus`, U1/U2/U3 disabled | same goal as our LAB SuperSpeed path |
| 0216 | reserve BL31 at 0x48000000 | tied to Jernej's TF-A; our boot chain differs |
| 0217 | clk a733: CCU definition fixes (modalias, parent/divider helpers) | kernel-dev: diff against our base CCU |
| 0229 | pmdomain: sunxi: pck600: set `pd->pck` in probe (author "Codex <codex@local>") | **bug also in mainline master and linux-next 20261208** (`sun55i-pck600.c` line 79 reads `pd->pck`, never assigned): NULL dereference only on a domain-transition timeout |
| PR [#11778](https://github.com/armbian/build/pull/11778) (open, 2026-12-08) | NPU (etnaviv) 0230-0234 | out of scope |

Open armbian/build PRs found (`gh search prs --repo armbian/build` for `sun60iw2`, `A733`, `cubie`,
`sun60i`, 2026-12-09): #11778 (NPU, edge), #11729 and #11740 (Orange Pi 4 Pro, **vendor** kernel
PCIe reset / NVMe recovery), #10712 (A733 + Orange Pi 4 Pro for 7.2, stale since 2026-11-10). None
touches the items C1-C5.

### Highlights

**Ethernet GMAC210.** Armbian carries driver **v1**, where the A733 TX/RX delay step is 100 ps;
our v3 uses 180 ps (`txdly_step_ps = 180`, `rxdly_step_ps = 180` in `dwmac-sun55i.c`). Armbian's
1200/1000 ps and our 2160/1800 ps both program **12 and 10** in the delay fields: the same hardware
setting. `rgmii` vs `rgmii-id` makes no difference with the generic PHY driver. Consequence: when
Armbian moves to GMAC v3 (or the coming v4), their DTS must change to 2160/1800, otherwise v3's
`sun55i_gmac200_validate_delay()` rejects the values ("must be a multiple of 180ps") and GMAC0 does
not probe. v1 already enables per-channel interrupts (multi-MSI, commit message of 0039), so the
interrupt storm fixed by 686b5f47f8cc applies to Armbian (C1). EEE off on both sides (0208, our 0005).

**AXP318W.** v6 vs v9: same regulator descriptions. **eldo1** (LPDDR5 VDD2L): Armbian 0.90-1.10 V
always-on without a consumer; the regulator core does not change a voltage that is inside the range,
so it stays at boot0's value. Our 1.075 V pin is a factory-voltage policy (decision 0019), not a fix.
Armbian's `vcc-dram` regulator is 1.05-1.10 V; the S9 v7 discussion moves the VDD2H max to 1.12 V
(docs/upstream-state.md, S9). Any change here is a voltage: human gate, not a candidate.

**USB / DWC3 (issue #155).** Issue #155 says Armbian runs the DWC3 high-speed only, without the
combo PHY. That is true for 0055/0056 alone, but **0215 overrides it**: `phys = <&usbphy 2>,
<&combophy0>`, `maximum-speed = "super-speed-plus"`, `snps,dis-u1/u2-entry-quirk`, and 0214 adds a
USB 3.1 mode to Jernej's combo PHY driver (shared pipe region mapped with `devm_ioremap()`). So at
41ca6b3 Armbian has a SuperSpeed path too, still on `dwc3-of-simple`. The board file still says
"TODO: DWC3 USB2 hub / AIC8800 enumeration is still being validated". 0213 implements what our LAB
0032 does with register pokes: the PHYSOFTRST pulse after CSFTRST as a DT quirk
(`snps,phy-soft-reset-after-csftrst`, "phase-align the 60 MHz UTMI clock"), and the
SERDES_USB3_BGR bits 20 (PIPE select) and 21 (UTMI select) as CCU muxes set by
`assigned-clock-parents`, where our `lab_bgr` writes 0x00030010 to 0x06c00008.

**Combo PHY / PCIe.** Two separate implementations (Jernej in Armbian, Alastair in ours), neither
upstream. Armbian 0064 enables the PCIe slot on the A7A. Nothing to send either way until one of
them is posted upstream.

**RTC HYM8563.** Both trees describe the HYM8563 and the SoC RTC; only our LAB 0037 makes the
HYM8563 `rtc0` (hctosys/systohc).

**CPU DVFS.** Armbian's 0069-0075 is a proper sunxi-ng CPU CCU with DT binding, speed bins read from
the eFuse (nine voltage tables), the DSU parked at 780 MHz, `regulator-ramp-delay` (commit message:
without it the big cluster hangs at 2 GHz) and the backup mux on the periphery PLL during relock.
Our LAB 0035/0036 has none of these (no speed bins: "other chips may need more voltage"). Our
finding 0019 measured 10/10 warm reboots at max frequency on our LAB kernel; Armbian has no
reboot-specific handling.

**Thermal.** Armbian 0087 says the sensors are "big cluster, DRAM, NPU, little cluster, GPU, in that
order" and 0089 cools `cpu6` (A76) from sensor 0 and `cpu0` (A55) from sensor 3. Our finding 0010
measured the opposite on the BSP kernel (A76 load: sensor 3 83.8 °C vs sensor 0 79.5 °C) and the BSP
driver defines agree (`CPUL_SENSOR_NUM 0`, `CPUB_SENSOR_NUM 3`); only the BSP DT zone names are
swapped. If finding 0010 is right, Armbian throttles each cluster from the other cluster's sensor.

**Watchdog.** Same node on both sides (0077 vs our release 0022).

**AIC8800.** Armbian: `radxa-aic8800` extension, latest `radxa-pkg/aic8800` USB DKMS + firmware
`.deb` (`AIC8800_TYPE="usb"`), modules `aic_load_fw_usb aic8800_fdrv_usb aic_btusb_usb`; PM0/PM1
enables in 0056. Ours: Radxa's `aic8800-usb` 5.0 built out of tree (decision 0005), PM0/PM1 in LAB
0032. Same driver source family.

## Suggestions

Candidate fixes for an armbian/build PR (DOD-ARM-02). Each one needs a test on the Armbian image
(M6 step 2) before it is proposed; posting is a human gate (CLAUDE.md rules 2/4).

| # | Candidate | Our evidence | Already in Armbian / open PRs / upstream? |
|---|---|---|---|
| C1 | Backport 686b5f47f8cc "net: stmmac: Clear DMA errors for multi-channel interrupts" (Maxime Chevallier) into `sun60iw2-7.3` | finding 0012 (board freezes under `iperf3 --bidir` without it) | not in Armbian; not in v7.3.8 nor stable-queue `queue-7.3` (2026-12-08). It carries `Fixes:` tags (6ccf12ae111e, 1b9707e6f1a9, the latter in v7.3), so a stable 7.3.y may pick it up: re-check stable before posting and drop the Armbian patch if it lands |
| C2 | Backport a256b8c8083e "pinctrl: sunxi: a733: do not switch the mux to read IRQ lines" (Vinicius Pedrosa), adapted to Armbian's 0019/0040 | series.txt item 1: card-detect on PF6 stops after the first read | not in Armbian (`irq_read_needs_mux = true` in 0019/0040); mainline since v7.4-rc6; cannot reach 7.3.y stable (A733 pinctrl is not in 7.3) |
| C3 | 8250_dw A733 UART (Vinicius Pedrosa, v2 driver + binding v3) | series.txt item 6: console interrupts stop after a termios change | not in Armbian; **still under review**, author announced a next revision with a divisor fix (docs/upstream-state.md S6). Wait for that revision |
| C4 | Swap the cluster sensors in Armbian 0089 (sensor 0 = A55, sensor 3 = A76) | finding 0010 (BSP load test + BSP driver defines) | not in Armbian; Jernej's A733 THS is not on lore as far as our tracking shows (lore search pending, see below). Best reported to Jernej as well, since the mapping comes from his patch |
| C5 | Cubie A7A `aliases { rtc0 = &hym8563; rtc1 = &rtc; }` | our LAB 0037 | not in Armbian; needs a check on the Armbian image that the SoC RTC is `rtc0` there too |

Not candidates: eldo1 pin (policy, voltage gate), LAB 0032-0036 (superseded by Armbian's own code),
release 0020/0021/0022 (Armbian has equivalents), SCP clocks (no SCP firmware in `edge`), GMAC
delays (same register values).

Notes for Armbian, not a patch from us: when they update the GMAC series to v3/v4, 0045's delays must
become 2160/1800 ps. The pck600 `pd->pck` bug (Armbian 0229) is also in mainline and linux-next: an
upstream fix should come from its author or be offered after a lore search.

Suggestions for our project:

- Issue #155 (intermittent HCRST timeout): try Armbian's 0213 approach (PHYSOFTRST after CSFTRST,
  UTMI/PIPE muxes from the SerDes CCU 0048/0049) instead of `lab_bgr`/`lab_softrst`; it is also the
  only upstreamable shape of those hacks found so far. Correct the #155 note: Armbian is not
  high-speed only (0215).
- CPU DVFS: Jernej's 0069-0075 is the better base than our LAB 0035/0036 (speed bins, ramp delay,
  DSU). Adopting it changes CPU voltages and OPPs: human gate (decision 0018/0019 area).
- mmc tuning 0078-0085: check whether our SD/eMMC run below their possible speed modes.

## Limits of this comparison

- lore.kernel.org and the git.kernel.org web UI answered with a bot check to scripted requests on
  2026-12-09, so the lore searches (for C4, C5 and the pck600 fix) were **not** done. The stable
  checks used `git fetch` of `stable/linux.git` `linux-7.3.y` (v7.3..v7.3.8, 6766 commits) and a
  sparse clone of `stable-queue.git`. Before any C-item goes into a PR, repeat the lore search by
  hand (global rule).
- Patches were compared by subject, author, touched files and targeted reads, not by a full diff.
- Armbian's image has not been built or booted yet (M6 step 2).
