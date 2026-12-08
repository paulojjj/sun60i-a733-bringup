# 0006 — Base B (sunxi/for-next + series): assembly and regulator review

Date: 2026-11-29 · Issue #16 · Branch `t/16-base-sunxi-for-next` · Decision: `docs/decisoes/0003-base-sunxi-for-next.md`

## Assembly

- Base `sunxi/linux.git` @ `abcb290978fb`, nine series from `series.txt` applied with `b4 shazam`,
  then `patches/0001-0005`. All apply (log: `logs/build-base-b.log`). Full build: 55 min, EXIT=0, on 2026-11-29 at 20:15, done by kernel-dev in `../wt/work-b`. The A7A DTB was rebuilt at 21:10 with patch 0006. Artifacts in `out/` (`7.4.0-rc1-a733bringup+`).
- Three upstream patches do not apply as posted. In each one, a single context line
  differs from the base. They were rebased in `patches/` without changing the `+`/`-` lines:
  Mazzini v3 1/3, AXP318W v9 5/5 and GMAC210 v3 1/5.
- `build.sh` defaults to `CROSS_COMPILE=aarch64-linux-gnu-`. The lab VM only has
  `aarch64-none-elf-`, so you need to export `CROSS_COMPILE=aarch64-none-elf-`.

## Regulators: Andre's DTS (v6) × running BSP

Sources:
- **DTS**: `sun60i-a733-cubie-a7a.dts` from the v6 series (applied in `work/linux`).
- **BSP**: `docs/achados/0004-bsp/45-regulator_summary.txt`, actual voltage with the BSP kernel running
  (M1).
- **Schematic**: Radxa Cubie A7A, pp. 4 and 7 (images `0006-base-b/70..74-*.png`).

The Linux regulator core does two things that matter here:
1. If the current voltage is outside `[min, max]`, it **reprograms** the PMIC at probe.
2. ~30 s after boot, it **turns off** the rails that have a DT node, no `always-on` and no
   consumer.

Rails **without a node** in the DT (eldo2–5, aldo2–4, aldo6, bldo3, bldo5, cldo4, dldo2–5) are left
unconstrained and **are not touched**.

| Rail | DTS name | DTS min–max (mV) | always-on | BSP (mV) | Status |
|---|---|---|---|---|---|
| dcdc1 | vcc-wifi-hub-pci-gpio-led | 3300 | yes | 3300 | ok |
| dcdc2 | vdd-sys-dram-ve-combo | 800 | yes | 800 | ok |
| dcdc3 | vdd-cpub | 800–1050 | yes | 800 | ok |
| dcdc4 | vdd-gpu | 800–960 | no | 800 | ok. No GPU driver: should turn off in 30 s (expected) |
| dcdc5 | vdd-cpul | 800–1050 | yes | 800 | ok |
| dcdc6 | vcc-draml-vddq | 500–600 | yes | 560 | ok |
| dcdc7 | vcc-dram | 1050–1100 | yes | 1080 | ok |
| dcdc8 | vcc-ufs-io | 1200 | no | 1200 | ok. No UFS: may turn off |
| dcdc9 | eldo-input | 1240–1260 | no | 1240 | ok. Stays on because it is `eldoin-supply` |
| **eldo1** | **vcc09-lpddr5** | **900** | yes | **1075** | **DIVERGES: the kernel will lower it from 1.075 V to 0.9 V with the DRAM in use** |
| eldo6 | vdd-cpus-usb | 800 | yes | 800 | ok |
| aldo1 | vcc-pl-usb | 3300 | yes | 3300 | ok |
| aldo5 | vcc-ac101-codec | 3300 | no | 3300 | ok. No consumer: may turn off (codec only) |
| bldo1 | vcc-pe-pk-mcsi | 1800 | no | 1800 | ok. Consumer: `vcc-pe-supply` |
| bldo2 | vcc-lvds-lcd | 1800 | no | 1800 (unused) | ok |
| bldo4 | vcc18-codec | 1800 | no | 1800 | ok |
| cldo1 | vcc18-lpddr | 1800 | yes | 1800 | ok |
| cldo2 | vcc18-hdmi | 1800 | no | 1800 | ok |
| cldo3 | vcc-pll-dram-avcc | 1800 | yes | 1800 | ok |
| cldo5 | vcc-pc-combo | 1800 | no | 1800 | ok. Consumer: `vcc-pc-supply` |
| dldo1 | vcc-efuse | 1800 | yes | 1800 | ok |
| dldo6 | vcc-ufs | 2500 | no | 2500 | ok |
| swout1 | vcc-pd-pj-lcd-ephy | — | no | 3300 (dc1sw1) | ok. Consumers: PHY and `vcc-pd/pj` |
| swout2 | vcc-io-sd-emmc-ph-usb | — | yes | 3300 (dc1sw2) | ok |
| rtcldo | vcc-rtc | 1800 | yes | 1800 | ok |

### Critical divergence: eldo1 (LPDDR5 VDD2L)

- The **schematic** marks ELDO1 = **0.9 V** → `VCC09-VDD2L` (p. 4, image 71). Andre's DTS follows the
  schematic.
- The **running BSP** shows eldo1 at **1.075 V**. The BSP kernel declares 500–1500 mV, with no fixed
  voltage, so whoever programmed 1.075 V was boot0/U-Boot, during DRAM initialization. Mainline boots
  with the same bootloader and therefore also finds 1.075 V.
- Consequence: at AXP318W probe, mainline changes the LPDDR5 VDD2L from 1.075 V to 0.9 V with the
  DRAM in use. This may work, or it may corrupt memory or hang.
- It is still unknown why boot0 uses 1.075 V: DRAM profile, frequency or a table error.

**Human's decision (2026-11-29, ~21:00):** option 1, with a fixed voltage. It is in
`patches/0006-LAB-ONLY-cubie-a7a-keep-eldo1-at-1.075V.patch`, which never goes upstream.

Options that were presented:
1. **Conservative first boot (recommended):** a local, lab-only patch that sets eldo1 to
   `min = max = 1075000` (source: BSP measurement). Or else removes `min/max` from eldo1, in which case the
   kernel does not touch the voltage. That way the first boot is free of this variable. Afterwards 0.9 V can be
   tested in isolation, with `memtester`.
2. Boot with the DTS as is (0.9 V) and observe. The risk lies with the DRAM, but the safe (BSP) kernel
   stays in the extlinux menu, so the lab recovers by cutting power.
3. Ask Andre and Enzo on the list which voltage their boot0 uses. This also counts as an
   A7A report.

### Minor divergences (no electrical risk, to be reported)

- `vcc-pk-supply = <&reg_aldo1>` (3.3 V). In the schematic, VCC-PK comes from **BLDO1 (1.8 V)**, together
  with VCC-PE and VCC-MCSI. Enzo's v7 already fixes this (decision 0003). With the pinctrl's automatic
  voltage detection (series 2) the effect is smaller, but the value is wrong.
- `vcc-pg-supply = <&reg_aldo1>` matches the schematic: VCC-PG comes from VCC-PL (ALDO1) through RA19 0R. The BLDO5 → VCC-PG on p. 4 is an assembly option. Likewise, VCC-PD (R251) and VCC-PJ (R107) come from VCC33-LCD (SWOUT1), as in the DTS.

## Risks still open (outside the regulator)

- There is no watchdog node. A hang can only be recovered by cutting the power (the lab already does this).
- There is no `reserved-memory` for BL31: check that the ATF memory is kept outside Linux.
- Without OPP/cpufreq, the CPUs stay at the frequency the bootloader left them at.
- `EEPROM_AT24=y` in the fragment: the board's EEPROM is in the DTS (`vcc-supply = aldo1`).

## Update 2026-12-07: ELDO1 at 0.9 V tested (#64, human-authorized lab test)

- BSP 5.15 read-out: ELDO1 register 0x3a = 0x17 = 1.075 V. The BSP kernel declares 500-1500 mV
  and does not set it, so this is the value boot0 programs (`logs/20261207-223424-seguro-eldo1-read`).
- Radxa forum (https://forum.radxa.com/t/31924, post 2, not Radxa staff): 0.9 V is the nominal
  VDD2L value; the real DDR voltage depends on the DRAM parameters. Follow-up (post 3) unanswered.
- Lab test: release kernel `7.4.0-rc6-a733bringup-r4+` on the test entry, DTB with eldo1
  min = max = 0.9 V (only the DTB differs from the release artifacts):
  - `logs/20261207-224339-cd55a3940952`: eldo1 read-back 900 mV (reg 0x10), memtester PASS
    (903 MB x 8 processes x 3 loops, ~7.2 of 8 GB), cpufreq stress 120 s PASS (max 77 C), no
    oops or memory corruption in dmesg/serial.
  - `logs/20261207-225707-cd55a3940952`: 20/20 boots, eldo1 900 mV, no oops/corruption in the
    serial log (only journald "uncleanly shut down" after the power cuts).
- Reading: 0.9 V is stable in these short tests. The release kernel keeps 1.075 V (patch 0006)
  until a 24 h soak at 0.9 V passes and the human decides (regulator gate).
