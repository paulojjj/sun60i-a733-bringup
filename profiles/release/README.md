# Build profile `release` (issue #52)

`PROFILE=release scripts/build.sh` builds the trixie release kernel from the repo alone:
`base.conf` + `series.txt` + `patches/` + `profiles/release/patches/` (with `git am --3way`) +
`config/*.config` + `profiles/release/release.config`. The output has `manifest.json`
(`"profile": "release"`, `patch_count`) and `patches.txt` (every commit on top of the base).
In CI: run "Build e lab" by hand (`workflow_dispatch`) with `profile: release`.

## Where the patches come from

They are exported (`git format-patch`) from the tree of the kernel tested on the board in Phase 4
(finding 0011) and in the Ethernet validation (finding 0012): worktree `../wt/f4`,
`6330b60ee..75a2ef347` (0001–0032) plus `694cb6900` (0033). That tree is
`series.txt` items 1–9 (item 9 at **v6**) + `patches/0001–0006`; the stmmac fix is now
`series.txt` item 10 instead (same code as the tested `d7e8918c3`, kernel `out-f4f`).

They are files, not `b4 shazam` lines, because the consolidated tree needed one hand-resolved
conflict (PCIe nodes against `thermal-zones` in `sun60i-a733.dtsi`, finding 0011) and USB 3.0 7/11
is left out.

| Patches | What | Source | Status |
|---|---|---|---|
| 0001–0005 | Combo PHY binding/driver, A733 PCIe host, PCIe + combo PHY nodes | Alastair D'Silva PCIe **v1**, `20261125062948.1234677-1-alastair@d-silva.org` (board enables not taken) | v2 under review (Bjorn Helgaas asks for a multi-Root-Port binding; v3 likely, #72); `CONFIG_PCIE_SUNXI` off (does not build on this base, M5 #62) |
| 0006–0013 | USB 2.0 PHY binding/driver, USB2 clocks, DWC3 binding/glue, xHCI W1C quirk, USB 3.0 nodes | Alastair D'Silva USB 3.0 **v1**, `20261127073231.1776847-1-alastair@d-silva.org` (combo PHY USB 3 mode and board enables not taken) | v2 under review (Greg Kroah-Hartman asks for a per-subsystem split, #72) |
| ~~0014–0018~~ | (removed) sun4i-usb PHY + EHCI/OHCI bindings, mbus-msi-lite2 critical, sun4i-usb A733 support, USB 2.0 host nodes | Alastair D'Silva USB 2.0 host **v1**, `20261127100808.2292229-1-alastair@d-silva.org` | 0014/0017 replaced by `series.txt` item 11 (sun4i-usb v4, M7 step 2); 0015/0016/0018 replaced by `series.txt` item 12 (USB 2.0 host **v3** 1-4, `20261213013127.3204917-1-alastair@d-silva.org`; 0016 was dropped upstream in v2) |
| 0019 | **LAB-ONLY** serdes label between the USB 3.0 and PCIe series | ours | LAB-only (series glue) |
| ~~0020~~ | (removed) Cubie A7A USB-A VBUS (PL2/PM5) and EHCI1 | ours, decision 0008, finding 0009 | PL2 + EHCI1/OHCI1 part replaced by USB 2.0 host v3 6/8 (`series.txt` item 12, same GPIO and polarity); the PM5 part is LAB 0042 |
| 0021–0022 | A733 watchdog binding + node | ours, finding 0009 | candidate for upstream |
| 0023–0027 | A523 THS v6 | Mikhail Kalashnikov, `20260913145527.18148-2-iuncuim@gmail.com` (series of 5) | under review; v7 exists with **identical code** (`git patch-id --stable` equal for all five, only the 1/5 message changed; #72), so no change needed. A review bot flags `sun55i_a523_ths_calibrate()`; the A733 uses its own `sun60i_a733_ths_calibrate()` (0030) |
| 0028–0031 | A733 SID + THS | ours, decision 0010, finding 0010 | candidate for upstream |
| 0032 | **LAB-ONLY** DWC3 host, PM0/PM1 Wi-Fi enables, Armbian combo PHY driver, `dwc3.lab_bgr` / `dwc3.lab_softrst` | ours + Armbian 0050, findings 0008/0011 | LAB-only |
| 0033 | **LAB-ONLY** combo PHY: `dev_err_probe()` on probe deferral | ours, finding 0012 | LAB-only (log level only) |
| 0034 | **LAB-ONLY** cubie-a7a: restore the `reg_dcdc1` label (v7 dropped it; vin-supply of the Wi-Fi enables) | ours, decision 0007 | LAB-only (no electrical change) |
| 0035 | **LAB-ONLY** A733 CPU PLL clock driver (`ccu-sun60i-a733-cpupll.c`, port of the BSP driver) | ours, decision 0016, #89 | LAB-only; upstream plan in `docs/upstream-state.md` (follow the A523 CPU CCU series) |
| 0036 | **LAB-ONLY** CPU clocks, OPP tables (this board's BSP voltages), CPU cooling / power_allocator | ours, decision 0016, #89 | LAB-only |
| 0037 | **LAB-ONLY** cubie-a7a: HYM8563 as `rtc0` (aliases) | ours, #106 | LAB-only (alias choice) |
| 0038 | **LAB-ONLY** combo PHY: USB3 SerDes clock at 100 MHz as in the BSP (`combo0_usb_phy_init()`) | ours (BSP value), #155 | LAB-only (no measurable effect, finding 0021) |
| 0039 | **LAB-ONLY** combo PHY: `lab_golden=` selects when the PR 10712 golden table is written (default unchanged) | ours, diagnostic, #155 | LAB-only (diagnostic) |
| 0040 | **LAB-ONLY** DWC3: `lab_u2rst=` keeps the U2P0 PHY in reset while SIDDQ is cleared (Armbian sun60iw2-7.3 0213 order) | ours, #155 | LAB-only |
| 0041 | **LAB-ONLY** DWC3: `lab_u2rst` on by default: xhci HCRST 0.2 ms as on the BSP | ours, finding 0021, #155 | LAB-only (the clean fix belongs in the U2 PHY driver) |
| 0042 | **LAB-ONLY** cubie-a7a: PM5 switch (upper USB-A and J4 VBUS, behind the hub on the DWC3) always on | ours (from 0020), finding 0009 (schematic V1.10 p. 14) | not part of the USB 2.0 host series; goes upstream with the DWC3/hub board enable, if ever |
| 0045 | **LAB-ONLY** cubie-a7z: PM0/PM1 Wi-Fi enables (`regulator-fixed`), `reg_dcdc1` label | ours, decision 0031, #232 | LAB-only; does not touch the A7A device tree |
| 0046 | **LAB-ONLY** watchdog: sunxi: restart the Cubie A7Z through the watchdog (PSCI reset hangs) | ours, finding 0042, #232 | LAB-only; other boards keep PSCI |
| 0047 | **LAB-ONLY** phy: sun4i-usb: do not set INCRx alignment (PMU bit 8) on the A733: USB sends from addresses that are not a multiple of 16 run at less than half the speed | ours, finding 0042, #232 | LAB-only. Also applies to the A7A, **not tested there**. **To be dropped**: the H6 and A64 manuals require bit 8 when bursts are enabled; use `align_param=64` of the Wi-Fi driver instead (finding 0042) |

## LAB-only changes in the release kernel (DOD-KERN-02)

| LAB-only change | Where | Why it is needed | Record |
|---|---|---|---|
| eldo1 pinned at 1.075 V | `patches/0006` | factory (boot0/BSP) value; SAFE-01 | decision 0019, finding 0006, #64 |
| Armbian Cadence combo PHY driver + `serdes@6c00000` (cldo5) | profile 0032, `CONFIG_PHY_SUNXI_CADENCE_COMBOPHY_LAB` | USB 3.0 pipe clock; without it the xHCI times out | finding 0008, finding 0011 (E-runs), decision 0015 |
| `dwc3.lab_bgr` (`USB3P1_BGR = 0x00030010`) | profile 0032, `drivers/usb/dwc3/core.c` | without it xHCI HCRST times out (-110) | finding 0008, finding 0011, decision 0015 |
| `dwc3.lab_softrst` (host-only soft reset as the BSP) | profile 0032 | DCTL soft reset does not clear | finding 0008, finding 0011, decision 0015 |
| DWC3 in host mode | profile 0032 | hub + Wi-Fi sit behind it | finding 0011 |
| PM0/PM1 Wi-Fi enables (`regulator-fixed`) | profile 0032 | AIC8800 power and chip enable | decision 0007 |
| serdes label glue | profile 0019 | two series name the node differently | finding 0011 |
| combo PHY `dev_err_probe()` | profile 0033 | quiet the probe-deferral error (dmesg criterion) | finding 0012, decision 0011 |
| AIC8800 Wi-Fi driver (out of tree) | not in this build; `patches-lab/aic8800/` | Wi-Fi | finding 0008, #61 (DKMS) |

Every row now has a decision record (0004, 0007, 0011, 0015; the AIC8800 one is #61). DOD-KERN-02 still needs the list in DOC-02 (#57).

## Not yet validated

- Built on `series.txt` item 9 **v6** (the tested tree). After #69 (v7) merges, the DTS patches
  (0005, 0013, 0018–0020, 0032) must be checked against v7 and the profile rebuilt.
- The kernel tested on the board (`out-f4b`/`out-f4f`) had a different `LOCALVERSION` and, for
  `out-f4f`, lockup detectors; compare `patches.txt` and `config` against them (#52 evidence).

## Local check (2026-12-07, VM)

`PROFILE=release CROSS_COMPILE=aarch64-none-elf- scripts/build.sh` on this branch: 63 commits on
top of the base, `kernel_head` `1f6aed28d79c`.
- Patch subjects = the tested tree (`../wt/f4` `abcb290978fb..694cb6900` + Maxime's fix), minus the
  withdrawn masking patch; only the stmmac fix position differs (now `series.txt` item 10).
- `config` = `out-f4b/config` (no difference in any `CONFIG_` line).
- Source tree vs the tested `out-f4f` tree (`d7e8918c3`): only `drivers/pinctrl/sunxi/`
  (3 files, +10/-3), i.e. series 8 v3 -> v4 and the rebased `patches/0001` from #66 (lab smoke-tested
  there).

## Series 9 v7 (#69, merged 2026-12-07)

With `series.txt` item 9 at v7, two patches differ from the v6 profile (they were staged in
`v7/` until #69 merged, then moved into `patches/`):
- **0020** (USB-A VBUS + EHCI1/OHCI1): context conflict only (v7 sorts the board nodes and moved
  `&i2c0`/`&mmc0`); rebased with `&ehci1` after the CPUs and `&ohci1` after `&mmc0`. Same nodes and
  values; author and Signed-off-by kept (the content the human signed is unchanged).
- **0034** (new, LAB-ONLY): v7 dropped the `reg_dcdc1` label that 0032 uses as `vin-supply` of the
  PM0/PM1 Wi-Fi enables; this puts the label back on `dcdc1`. No electrical change.

With those: the A7A DTB builds, and `CHECK_DTBS` gives the **same 10 warnings** as the tested f4
kernel (`docs/achados/0012-eth-validation/dtbs_check-f4.txt`: all from the LAB combo PHY/DWC3
nodes and Alastair's combo PHY binding), none new.
