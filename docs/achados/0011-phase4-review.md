# Finding 0011: bring-up review with the consolidated kernel (plan 0001, Phase 4)

Issue #29 (part of #22). Date: 2026-11-30. Patches: `patches-lab/phase4/`. Evidence: `0011-phase4/`.

## Summary

All kernel work now lives in one tree, `t29/consolidated` (worktree `../wt/f4`), built **without
KASAN**. With that kernel boot, Ethernet, USB (4 USB-A ports), THS, watchdog and Wi-Fi all work. Wi-Fi
ran 600 s under load with 0 oops, at RX 267 / TX 302 Mbit/s.

Each lab workaround was retested on its own. Still needed: the Armbian combo PHY driver, the
`USB3P1_BGR` write, the host-only soft reset of the DWC3, the DWC3 itself (for the hub and the Wi-Fi)
and the PM0/PM1 enables. No longer needed: KASAN and `lab,dma-32bit`.

## Consolidated kernel

Before this issue the kernel work was split in two lines:

- `t22/usb-vbus`: USB series plus VBUS;
- `t25/ths`: base B, watchdog and THS.

The kernel used for the THS run (`logs/20261130-210634-…`) therefore had **no USB host at all**.

`t29/consolidated` = `t22/usb-vbus` @ 3acef6f20 + watchdog (2 commits) + THS (9 commits). The
full list is in `patches-lab/phase4/consolidated-series.txt`. The only conflict was where the nodes
go in `sun60i-a733.dtsi` (the PCIe nodes against `thermal-zones`), and it was resolved by hand.

On top of that sits one LAB commit, `75a2ef347` (`patches-lab/phase4/0001-LAB-ONLY-…patch`):

- DTS:
  - DWC3 in host mode, with `phys = <&u2phy>, <&combo0_usb>`;
  - the Armbian `serdes@6c00000` node with the `cldo5` supply;
  - the PM0/PM1 Wi-Fi enables (decision 0007).
- Armbian Cadence combo PHY driver (`CONFIG_PHY_SUNXI_CADENCE_COMBOPHY_LAB`).
- The two `dwc3/core.c` workarounds behind kernel command-line switches, both on by default:
  - `dwc3.lab_bgr`;
  - `dwc3.lab_softrst`.
- Removed from the earlier LAB state: `lab,dma-32bit` (and its xHCI quirk), the CCU diagnostic dumps
  and the `xhci_reset` prints.

Config: base B config (`out-ths`) + `PHY_SUN60I_U2PHY`, `PHY_SUN60I_COMBOPHY`,
`PHY_SUNXI_CADENCE_COMBOPHY_LAB`, with no KASAN or KFENCE. `PCIE_SUNXI` is left **off**: the PCIe
series driver does not build on this base, because it uses the old DWC macro names
(`PCIE_TIMER_CTRL_MAX_FUNC_NUM`, `COHERENCY_CONTROL_1_OFF`). This is for M3.

The aic8800 5.0 driver is rebuilt against this kernel (`../wt/aic-f4`, stripped `.ko` in `updates/`).
Artifacts are in `../wt/out-f4`.

## Before × after

| workaround | test | result | verdict |
|---|---|---|---|
| (none of the LAB DTS: DWC3, PM0/PM1) | E0 `run.sh out-f4 …`, kernel without the LAB commit | EHCI1 works (PNY on the lower port, 37 MB/s). No hub, no J4, no Wi-Fi: `usb-vbus` FAIL (1 disk), `wifi-bsp` FAIL (no wlan). | the hub and the Wi-Fi sit behind the DWC3. **EHCI/OHCI plus VBUS is not enough.** |
| all LAB on | E1 `run.sh` + `ENTRY=2 run-sem-tx.sh wifi-bsp` | xHCI USB 3.1. 2 disks: 137 MB/s USB 3 and 32 MB/s USB 2. Wi-Fi: connects, 600 s stable, 0 oops, RX 267 / TX 302 Mbit/s, internet 127 Mbit/s. Eth 938/938. THS: 5 zones. | reference state |
| `USB3P1_BGR = 0x00030010` | E2, entry `teste-dwc3.labbgr` (`dwc3.lab_bgr=0`) | The Armbian driver leaves `0x00330033`. GSNPSID still reads 0x33313130, but `xhci-hcd: can't setup: -110` (HCRST timeout). | **still needed** |
| host-only soft reset (PHYSOFTRST, as in the BSP) | E3, entry `teste-dwc3.labsoftrst` (`dwc3.lab_softrst=0`) | `DWC3 controller soft reset failed`, then probe -110 | **still needed** |
| Armbian combo PHY driver | code reading only (**not tested on hardware** without it) | the PCIe series driver (`phy-sun60i-combophy.c`) only accepts `PHY_TYPE_PCIE`, with no USB3 mode. Without a USB3 pipe the xHCI hung (finding 0008). | **still needed**, until Alastair's USB3 combo PHY patch (7/11) appears |
| KASAN kernel | E1 | normal kernel: Wi-Fi stable for 600 s, 0 oops (no like-for-like throughput run with KASAN is logged, so no speed-up is claimed) | **removed** (the cause was RF, finding 0008) |
| `lab,dma-32bit` | E1 (8 GB, no quirk) | 600 s, 0 oops. A single 600 s run on the 8 GB board; the M2 soak and Phase 5 regression runs will widen this | **removed** |
| systemd `RuntimeWatchdogSec=15` | E4 `ENTRY=2 run-sem-tx.sh watchdog` | systemd: `Using hardware watchdog 'sunxi-wdt'`, set to 16 s. The test reset came 9.0 s after feeding stopped (T = 10 s). | **keep**: before the DTS watchdog node it did nothing on mainline; now it really resets a hung board |
| `0006-LAB-ONLY` eldo1 1.075 V | — | not retested | waiting for Radxa's answer (draft 0001) |
| extlinux entries 4–9 (`mem=`, `slub_debug`, `eldo09`, `wifi-mem2g`) | 2026-12-01, `logs/20261201-103134-extlinux-renumber` | removed (backup `extlinux.conf.bak-20261201` on the board). Serial menu now: 1 `seguro`, 2 `teste`, 3 `wifi`, 4 `teste-usbvbus`, 5 `teste-wdt`, 6 `teste-dwc3.labbgr`, 7 `teste-dwc3.labsoftrst`; entry 7 booted with `dwc3.lab_softrst=0` | **done**. The E2/E3 commands below used the old numbers 12/13, which are now 6/7 |

## What becomes a patch, and where

- **USB3 combo PHY mode + `USB3P1_BGR`.** Both belong in the combo PHY driver's USB3 path:
  - the BSP writes `0x00030010` (HCLK b16, ACLK b17, USB2P0_PHY_RSTN b4; source: BSP
    `drivers/phy/sunxi-cadence-combophy.c`, finding 0008);
  - the Armbian driver writes `0x00330033`, which makes the HCRST hang.

  Action: report to the authors of Alastair's USB 3 series and of Armbian PR 10712 (Phase 6). No
  driver of our own while that series exists.
- **Host-only soft reset.** The A733 DWC3 (DWC_usb31, GSNPSID 0x33313130) does not clear
  `DCTL.CSFTRST` in host-only mode. The BSP skips it and pulses PHYSOFTRST. Upstream this would be a
  quirk in the A733 glue (`dwc3-generic-plat` match data) or in `core.c`. Report it to the DWC3 series
  author (Phase 6).
- **DWC3 + PM0/PM1 in the board DTS.** These become board patches once the combo PHY USB3 mode exists
  upstream.

## Not done / open

- eldo1 (Radxa): tracked in #64. The extlinux cleanup was done (a97ebdd, boot menu 1–7).
- `dtbs_check` of the LAB commit was not run: it is LAB-only and uses Armbian's non-upstream
  `allwinner,cadence-combophy` binding.
- Ethernet: the 24 h / 20-boot M2 run is still pending. This review used single runs.

## Evidence

All runs used kernel `75a2ef347`, except E0, which used the same tree without the LAB commit
(`08a1fa23d`). Logs are in `logs/` (VM); copies are in `0011-phase4/`:

| dir | run | command |
|---|---|---|
| `e0-no-lab/` | `logs/20261130-223356-4c9c966a5c8a` | `lab/run.sh ../wt/out-f4 boot usb-diag usb-vbus ths eth wifi-bsp` |
| `e1-lab-on/` | `logs/20261130-224508-4c9c966a5c8a` | the same, with the LAB commit |
| `e1-wifi-soak/` | `logs/20261130-225325-semtx-wifi-bsp` | `ENTRY=2 lab/run-sem-tx.sh wifi-bsp` |
| `e2-no-bgr/` | `logs/20261130-230730-semtx-usb-diag` | `ENTRY=12 lab/run-sem-tx.sh usb-diag` |
| `e3-no-softrst/` | `logs/20261130-230928-semtx-usb-diag` | `ENTRY=13 lab/run-sem-tx.sh usb-diag` |
| `e4-watchdog/` | `logs/20261130-231126-semtx-watchdog` | `ENTRY=2 lab/run-sem-tx.sh watchdog` |
| `extlinux-renumber/` | `logs/20261201-103134-extlinux-renumber` | `lab/console.py boot --entry 7 --power "lab/power.sh cycle"` after removing entries 4–9 |

`run-sem-tx.sh` writes no `manifest.json`. For E1-soak and E2–E4 one was written afterwards (2026-12-01, field `derived`): every run's serial banner is the same build as E1 (`#2 SMP PREEMPT Mon Nov 30 22:44:29 -03 2026`), whose `manifest.json` from `run.sh` names kernel `75a2ef347`.

In E1 the Wi-Fi scan check of `run.sh` fails only because `run.sh` does not copy the Wi-Fi
credentials; `run-sem-tx.sh` does. The scan saw the network "casa" at -47 dBm.
