# 0039 — Rebase on v7.4 final: three items dropped, REG-01 64/0

Date: 2026-12-21. Issue #217. Branch `t/217-rebase-v7-4`.

## What changed
- `base.conf`: `BASE_REF=v7.4-rc6` -> `v7.4` (tag `v7.4`, commit 87b69755c "Linux 7.4", checked on
  git.kernel.org on 2026-12-21). sunxi/for-next is still c9700803 (same as decision 0023), so
  `vendor/sunxi-for-next/` does not change; its 72 patches apply on v7.4 without conflicts.
- Dropped, because they are in mainline v7.4:
  - `series.txt` item 2, "pinctrl: sunxi: use automatic voltage detection on A733" v4. The patch
    reverse-applies on v7.4 for `pinctrl-sun55i-a523-r.c`, `pinctrl-sunxi.c` and `pinctrl-sunxi.h`;
    `pinctrl-sun60i-a733.c` differs only in context and already has
    `.io_bias_cfg_variant = BIAS_VOLTAGE_PIO_POW_AUTO`.
  - `series.txt` item 8, "pinctrl: sunxi: number the IRQ banks from the first one that has IRQs"
    v4 2/3 and 3/3: both reverse-apply on v7.4.
  - `patches/0001` (1/3 of the same series, rebased): v7.4 has the same driver change
    (`irq_bank = -1` / `last_bank = -1` in `pinctrl-sunxi-dt.c`, `a523_irq_bank_map` starting at 1,
    `a733_irq_bank_map`, `hw_bank` in `sunxi_irq_base_reg()`).
- The bad merge reported in linusw `for-next` on 2026-12-13 (`IRQ_REGS_OFFSET` added twice in
  `sunxi_irq_base_reg()`, conflict markers in `allwinner,sun55i-a523-pinctrl.yaml`, see
  `docs/upstream-state.md`) is not in v7.4: the offset is added once and the YAML has no markers.
- Everything else applies unchanged: series items 3-7 and 9-12, `patches/0002-0006`, the release
  profile. Kernel release of the test build: `7.4.0-a733bringup-v74+` (`KREL_SUFFIX=-v74`), 136
  patches, `kernel_tree` ffb835198bdaf9b5117b0cf36b4e88e98e27012d (`manifest.json`). It was built
  from the working tree of this branch before the commit, so `repo_sha` in the manifest is the
  parent `main` commit 412729e.

### Method note: false positives of `git apply -R --check`
A sequential check (each patch: reverse-applies -> upstream, else apply it) also flagged release
profile patches 0019, 0038 and 0044 as upstream. They are not: 0044 only deletes lines (its
reverse always finds its context) and 0019/0038 change lines whose post-image also occurs elsewhere
in the same file. The v7.4 tree still has the pre-image (`serdes-syscon = <&serdes_syscon>` in
`sun60i-a733.dtsi`, `clk_set_rate(..., 50000000)` and the duplicated `pm_runtime_enable()` in
`sunxi-cadence-combophy.c`), so they stay. Every "upstream" verdict here was checked against the
code, not only against `apply -R`.

## Tests (board: Cubie A7A, lab VM, 2026-12-21)

### REG-01 battery (`lab/run-release.sh out`, SOFT=1)
**64 PASS, 0 FAIL, `pass: true`**, 2043 s, no power cycle. The set of result names is identical to
the rc3 battery of finding 0037 (`battery-results.txt` here vs there: same 64 names).
Highlights: Ethernet iperf3 938/938 Mbit/s, link 1000/full; Wi-Fi 5 GHz (5765 MHz) RX 179 / TX 224
Mbit/s; memtester 902M x3; watchdog reset at 9.0 s (timeout 10 s); 4 USB disks, 1 at SuperSpeed;
BT scan 9 devices; THS 59-61 C idle; cpufreq stress 120 s, max 85 C.
Files: `0039-rebase-v7.4/battery-results.txt`, `battery-resultado.json`, `manifest.json`.

### Wi-Fi v74 vs rc3, same session
`lab/wifi-iperf.sh` (10 s per direction), 3 runs on v74, then a software reboot to rc3
(`trixie-pkg-prev`, `7.4.0-rc6-a733bringup+`), 3 runs, then back to v74. Same AP (BSSID
b4:b2:e9:47:82:9c, 5765 MHz).

| kernel | RX (board receives), Mbit/s | TX, Mbit/s |
|---|---|---|
| v74 | 187, 183, 192 | 225, 221, 230 |
| rc3 | 151, 172, 190 | 211, 216, 233 |

No regression: the ranges overlap, v74 is not lower. The battery's single floor run (RX 179 / TX
224 vs 201 / 264 in finding 0037) was radio variation. Not tested: an A-B-A order (v74 was only
measured before rc3).

### `make dtbs_check` (`sun60i-a733-cubie-a7a.dtb`)
The output on v7.4 is identical to the output on the rc3 tree (`../wt-r14`, r14 = rc3 tree):
`dtbs-check-v74.txt` vs `dtbs-check-rc6-r14.txt`, no new warnings. The existing warnings come from
the LAB-ONLY USB 3.0 / combo PHY nodes of the release profile (not upstream material).

### Not done
- The 20-reboot A/B campaign v74/rc3 was started and cancelled by the human (takes too long; the
  board was needed). It was killed during its first boot and counted no reboot. The software
  reboots that did run today (the battery's own and the 2 Wi-Fi A/B switches) all came up.
- While cancelling that campaign, killing `console.py` first made `run-reboot.sh` start its
  "back to the safe kernel" power cycle; it was killed with the plug off, and the board was powered
  on again into `trixie-pkg` (1 plug use, caused by the operator). Lesson: kill the script's
  process group before its `console.py`.

## State
Board on v74 (`trixie-pkg`), rc3 is `trixie-pkg-prev`. Merge to `main` and a new tag only with the
human's OK (base change is a human gate, decision 0030).
