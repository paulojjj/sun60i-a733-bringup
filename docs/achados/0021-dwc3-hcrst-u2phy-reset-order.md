# 0021 — Slow / timing-out xHCI host reset: the USB 2 PHY left reset before SIDDQ was cleared (#155)

Copies of each run's `resultado.json`, `manifest.json` and RESULT/METRIC lines: `docs/achados/dados-0021/<log dir>/`.

Date: 2026-12-09. Board: Cubie A7A V1.10. Kernels: release r9 (`7.4.0-rc6-a733bringup-r9+`, repo
71d0663) with diagnostic LAB patches 0039 (`sunxi_cadence_combophy.lab_golden=`) and 0040
(`dwc3.lab_u2rst=`), switched from the kernel command line.

## Symptom

On 1 of 129 r7 boots the DWC3 host never came up: `xhci-hcd xhci-hcd.1.auto: can't setup: -110`
after ~12.9 s (`logs/20261208-172842-2039efc198a2`), so the on-board USB 2 hub, Wi-Fi/BT and the
USB-A ports were missing for that boot.

## Per-boot metric

`lab/testes/boot.sh` now prints `METRIC xhci1_hcrst_ms`: the time from `xHCI Host Controller` to
`hcc params` for `xhci-hcd.1` (the HCRST in `xhci_gen_setup()`). The BSP takes 0.26 ms
(`docs/achados/0004-bsp/01-dmesg.txt`); every mainline boot took 135–222 ms. The -110 boot is the
tail of that slow reset (the long reset timeout is 10 s).

## Variants (10 boots each, same r9 kernel, `logs/` in `../wt/serdes100` with this branch)

| command line | log | xhci1_hcrst_ms |
|---|---|---|
| (default: golden table after reset release, U2P0 PHY reset released early) | `logs/20261209-111934-71d0663a89da` | 170–210 |
| `sunxi_cadence_combophy.lab_golden=0` (no golden table, as the BSP) | `logs/20261209-112647-71d0663a89da` | 172–218 |
| `sunxi_cadence_combophy.lab_golden=2` (table written with PHY0_RESET_N low) | `logs/20261209-113508-71d0663a89da` | 170–217 |
| `dwc3.lab_u2rst=1` | `logs/20261209-114222-71d0663a89da` | **0.2 on 9/9 boots** |

With `lab_u2rst=1` the LAB `USB3P1_BGR` write leaves `USB3P1_USB2P0_PHY_RSTN` (bit 4) low
(`00330033 -> 00030000`), so the U2P0 PHY (0x06b00000, the source of the DWC3's UTMI clock) leaves
SIDDQ while still in reset; the combo PHY init releases bit 4 afterwards. This is the order of
Armbian sun60iw2-7.3 patch 0213 ("phase-align the 60 MHz UTMI clock"). On all 9 boots the USB 3
disk linked at SuperSpeed and the AIC8800 re-enumerated (`a69c:8d81`). The tenth boot stopped
before Linux (`menu do extlinux não apareceu`, U-Boot scanning the USB disks; finding 0019).

The 1191-register "golden" table of the PR 10712 combo PHY driver, and the SerDes clock (r8, 100
MHz as in the BSP), make no measurable difference.

## Consequences

- LAB patch 0041 turns `lab_u2rst` on by default (r10); r10 is checked with a 60-boot campaign.
- The clean form (Armbian 0213: clear SIDDQ in the U2 PHY driver while its reset is held, plus the
  resistor trim) belongs in the USB 2 PHY driver, not in a DWC3 register poke: material for the
  M6 comparison and for whoever upstreams the A733 USB 3 path.

## r10: lab_u2rst on by default (LAB 0041), 2026-12-09

- 60-boot campaign `logs/20261209-120635-6a329e39a779` (`PER_BOOT="boot wifi-link mac"`):
  `xhci1_hcrst_ms` 0.2 on 55/55 measured boots, 0 `can't setup: -110`; `wifi_present`,
  `wifi_associated`, 5 GHz and IPv4 PASS 56/56; `eth_mac_stable` 56/56. The other 4 boots are the
  harness problem of #159 (`uname` sent before the shell was ready), not the kernel.
- SSD A/B (3 boots per round, `usb-vbus` on every boot): rounds with `lab_u2rst` on
  (`logs/20261209-125924-6a329e39a779`, `logs/20261209-132225-6a329e39a779`) and off
  (`logs/20261209-131108-6a329e39a779`, `logs/20261209-133302-6a329e39a779`). The three USB 2 sticks
  read on every boot in both modes. The A-DATA SD600Q on the USB 3 port linked at 5000M but its read
  failed (`uas_eh_host_reset_handler`, I/O error) in **both** modes, so the SSD failure is not caused
  by `lab_u2rst`; it matches the SSD instability already seen on 2026-12-08 (finding 0019) and
  reported by the human.
