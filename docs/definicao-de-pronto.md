# Definition of done: Debian 13 (trixie) on the mainline kernel, Radxa Cubie A7A

- **Version:** 0.1 (first version), 2026-12-06. Owner: product role (`.claude/agents/produto.md`).
- **Status:** **accepted** by the human on 2026-12-06 (decision 0012, issue #32), with all
  recommendations D1–D12. Changes to it follow the gate rules of the `produto` role.
- **Question it answers:** what is still missing before a user can run headless Debian 13 (trixie) on
  the mainline kernel on the Cubie A7A, and trust it?

## 1. How to read this file

- **Priority.** `must`: the release cannot ship without it. `should`: needed, unless a waiver is
  recorded in `docs/decisoes/`. `nice`: tracked, never blocks.
- **Status** (gap matrix, section 4). `met`: a manager-approved PR or result exists (rule 1 of
  `CLAUDE.md`). `partial`: evidence exists but is incomplete, was taken on another kernel/root, or
  has not been approved by the manager. `missing`: no evidence (unknown counts as missing).
  `blocked`: cannot progress without hardware, a human decision or someone else's work.
- **Release kernel / image.** The "release" is the trixie root (`mmcblk0p4`, extlinux entry
  `trixie`, finding 0013) booting a kernel built from this repository. Every result must name the
  repo commit, `uname -r`, the kernel commit (`manifest.json`), the date and the command. A result
  on another root (Radxa bullseye, entry `teste`) or on a worktree kernel counts as `partial`.
- **Board under test.** Cubie A7A V1.10, 8 GB RAM, no eMMC/UFS module (finding 0009, human
  confirmed), Wi-Fi antenna in the position recorded in finding 0008, lab switch as link partner,
  lab VM `10.1.50.102` as iperf3 server.
- **dmesg rule** (applies to every test): no error line from the subsystem under test and
  `dmesg_errors_unknown 0` in `lab/testes/boot.sh` (decision 0011).
- **Thresholds.** Each one cites its source: the SPEC goal, an external practice, or a BSP-vs-mainline
  baseline measured in this project. Where none fits, the number is marked **project choice** and is
  listed for the human in section 7.

## 2. Market references

| Ref | Source | What we take from it |
|---|---|---|
| R1 | `docs/SPEC.md` section 2 | the project's approved goals (20/20 boots, ≥ 900 Mbit/s, 24 h, NVMe, upstream) |
| R2 | decision 0011 (`t/20-eth-validation:docs/decisoes/0011-m2-dmesg-criterion.md`) | the dmesg rule |
| R3 | Armbian board support rules, <https://docs.armbian.com/contribute/board-support-rules/> | a "standard support" board needs a maintainer with the hardware who signs off at each release that it "has been tested, is stable, and ready for release"; automated tests are best effort |
| R4 | Debian wiki, <https://wiki.debian.org/InstallingDebianOn/Allwinner> | Debian supports only mainline kernels; "Stable" = "tested and confirmed working"; with a non-Debian kernel "you are on your own with regard to kernel updates and bootloader setup"; per-board notes list what does not work (Wi-Fi firmware, Ethernet) |
| R5 | KernelCI, <https://kernelci.org/> | automated boot and test of every new kernel on real boards: the model for our regression suite |
| R6 | kselftest, <https://docs.kernel.org/dev-tools/kselftest.html> | in-tree kernel test suite (used by KernelCI) |
| R7 | LTP, <https://github.com/linux-test-project/ltp> | userspace-facing kernel regression suite |
| R8 | stress-ng, <https://github.com/ColinIanKing/stress-ng> | CPU/memory/I/O stressors for the mixed soak |
| R9 | iperf3, <https://github.com/esnet/iperf> | throughput tool. Line-rate ceiling for TCP over 1000BASE-T is about 941 Mbit/s (computed: 1448 B payload per 1538 B on the wire with TCP timestamps); the SPEC's 900 is 96 % of it |
| R10 | fio, <https://fio.readthedocs.io/> | storage throughput and integrity jobs (`verify=`) |
| R11 | memtester, <https://pyropus.ca./software/memtester/> | userspace RAM test, already used in finding 0008 |
| R12 | Debian kernel handbook, <https://kernel-team.pages.debian.net/kernel-handbook/> and `make bindeb-pkg` | a kernel installed as a `.deb` that `dpkg`/`apt` can upgrade and remove |
| R13 | `u-boot-menu` (Debian trixie package), <https://packages.debian.org/trixie/u-boot-menu> | Debian's way to regenerate `extlinux.conf` on kernel install |
| R14 | DKMS, <https://github.com/dkms-project/dkms> | rebuild out-of-tree modules (AIC8800) on each kernel install |
| R15 | systemd `RuntimeWatchdogSec`, <https://www.freedesktop.org/software/systemd/man/latest/systemd-system.conf.html> | hardware watchdog fed by PID 1 |
| R16 | `Documentation/process/submitting-patches.rst`, `coding-assistants.rst` | upstream state, sign-off, `Assisted-by` |
| R17 | BSP baseline measured here: findings 0004, 0010, 0012 | BSP 5.15 numbers used where no external number exists |

## 3. Criteria

Common evidence for every row: `resultado.json` and the log directory from `lab/run.sh` (or
`run-sem-tx.sh` / `run-sem-serial.sh`), the repo commit, `uname -r` and `manifest.json`.

### 3.1 Boot and install

| ID | Capability | Prio | Test | Pass threshold | Ref |
|---|---|---|---|---|---|
| DOD-BOOT-01 | A user can rebuild the image from the repo | must | from a clean checkout at a tagged commit: `scripts/build.sh`, then `lab/prep-trixie.sh --mkfs` on a blank p4 (or blank card), following only the user guide (DOC-01) | boots to login on the first try; no manual step outside the guide | R3, R4 |
| DOD-BOOT-02 | Cold boot is reliable | must | `lab/run.sh --boots 20 <out> boot link` with the `trixie` entry; each boot a full power cycle | 20/20 reach login; `systemctl is-system-running` = `running`; 0 failed units; dmesg rule; 0 BOOT0 retries (issue #10) | R1, R2 |
| DOD-BOOT-03 | Warm reboot is reliable | must | 20 × `systemctl reboot` from the trixie root (new `lab/testes/reboot.sh`) | 20/20 back at login with the same checks as BOOT-02; 0 BOOT0 retries | R1 (SPEC "reboot"), issue #10 |
| DOD-BOOT-04 | Clean power-off | should | 5 × `systemctl poweroff`, then a power-on through the plug | the board reaches power-off (serial "reboot: Power down", PMIC off) and the next power-on boots; root fsck clean | project choice (sample) |
| DOD-BOOT-05 | Survives power loss | should | 20 hard power cuts while `fio` writes to the root (verify job), random cut time | 20/20 next boots reach login; ext4 journal replays without `fsck` errors; fio verify passes on the files closed before the cut | project choice; R10 |

### 3.2 Kernel

| ID | Capability | Prio | Test | Pass threshold | Ref |
|---|---|---|---|---|---|
| DOD-KERN-01 | The shipped kernel is reproducible from the repo | must | `scripts/build.sh` on a clean runner from `base.conf` + `series.txt` + `patches/` (+ a named LAB profile, if approved) | same `manifest.json` patch list and config as the tested kernel; no worktree-only commits | `CLAUDE.md` conventions, R5 |
| DOD-KERN-02 | Every LAB-only change is known and justified | must | list of LAB-only patches in the release kernel (eldo1 1.075 V, Armbian combo PHY, DWC3 `lab_bgr`/`lab_softrst`, PM0/PM1, AIC8800 out-of-tree), each with its decision/finding | list complete, each item in DOC-02, each with a decision record | decisions 0004, 0007; finding 0011 |
| DOD-KERN-03 | Kernel updates inside trixie | must | kernel delivered as `linux-image-*.deb` (`make bindeb-pkg`); install with `apt install ./…deb`; `extlinux.conf` regenerated (`u-boot-menu` or our hook) with the previous kernel kept as a fallback entry; then boot | new kernel boots; fallback entry boots; `apt remove` of the old kernel leaves a bootable system | R4, R12, R13; finding 0013 ("kernel copied by hand") |
| DOD-KERN-04 | Out-of-tree Wi-Fi survives kernel updates | should | AIC8800 driver packaged with DKMS; install a new kernel `.deb` | module rebuilt and loaded on the next boot; `wlan0` present | R14 |
| DOD-KERN-05 | Upstream-bound patches are clean | should | `checkpatch.pl --strict`, `make dtbs_check` | 0 checkpatch errors/warnings on upstream-bound patches; no new dtbs_check warning from our patches | `CLAUDE.md`, R16 |

### 3.3 Stability and safety

| ID | Capability | Prio | Test | Pass threshold | Ref |
|---|---|---|---|---|---|
| DOD-STAB-01 | Runs 24 h under mixed load | must | 24 h: `stress-ng --cpu 8 --vm 2 --vm-bytes 50%` + `iperf3 --bidir` (eth) + `fio` verify on microSD and a USB disk + Wi-Fi traffic; temperature logged every 60 s | no hang, oops, panic or watchdog reset; dmesg rule; fio verify 0 errors; temperatures recorded (see STAB-04) | R1 ("24 h without hanging"), R8, R10 |
| DOD-STAB-02 | Ethernet 24 h soak | must | `lab/testes/eth-soak.sh`, `SOAK_SECONDS=86400 CHUNK=600`, kernel with `patches/0007` | 0 errors; drops ≤ the BSP rate measured with the same test (decision 0012, D5); `carrier_changes` stays at the initial value; GMAC dmesg clean | R1 |
| DOD-STAB-03 | RAM is reliable with the radio on | must | `lab/testes/wifi-memtester.sh` (memtester while Wi-Fi transmits), 3 consecutive runs, plus memtester with the radio off | 0 memtester failures, 0 oops in all runs | R11; finding 0008 (RF coupling into DRAM DQ16/DQ18) |
| DOD-STAB-04 | Temperature stays safe without cpufreq | must | THS zones logged during STAB-01 | no critical-trip shutdown; peak ≤ the BSP peak under CPU load (83.8 °C, finding 0010) | R17 (finding 0010) |
| DOD-STAB-05 | Long reboot campaign | should | 100 cycles, alternating cold power cycle and `systemctl reboot` | 100/100 reach login with the BOOT-02 checks | project choice (5 × the SPEC sample) |
| DOD-STAB-06 | A hung board recovers by itself | should | `RuntimeWatchdogSec` enabled in the trixie image; `lab/testes/watchdog.sh` | reset within 2 × the timeout and the board boots back to login | R15; finding 0011 (E4: reset 9.0 s after feeding stopped) |
| DOD-SAFE-01 | Only factory voltages | must | `lab/testes/retrato.sh` on the release kernel vs the BSP (`lab/retrato-compara.py`) | every AXP318W rail at the BSP voltage; differences only on/off and explained | SPEC section 1 (out of scope: non-factory voltages); finding 0009 |

### 3.4 Peripherals

| ID | Capability | Prio | Test | Pass threshold | Ref |
|---|---|---|---|---|---|
| DOD-ETH-01 | Gigabit link | must | `link.sh` on every boot of BOOT-02 | 1000/Full on 20/20 boots, no flapping | R1 |
| DOD-ETH-02 | Line-rate throughput | must | `lab/testes/eth.sh`, iperf3 60 s forward and reverse | ≥ 900 Mbit/s each direction; ping loss 0 % | R1, R9 |
| DOD-ETH-03 | Simultaneous TX+RX throughput | should | `iperf3 --bidir` 600 s | each direction ≥ 90 % of the BSP baseline (BSP 931/933 Mbit/s, finding 0012) | R17; 90 % is a project choice |
| DOD-ETH-04 | Stable MAC address | should | read `eth0` MAC on 20 boots | identical on 20/20 boots (DHCP leases survive reboots) | project choice |
| DOD-WIFI-01 | Wi-Fi connects | must | trixie + NetworkManager, WPA2 AP on 5 GHz, on each boot of a 20-boot campaign | `wlan0` present and associated on 20/20 boots; firmware from a documented source | human priority (Wi-Fi before NVMe); R4 (non-free firmware note) |
| DOD-WIFI-02 | Wi-Fi under load | must | `lab/testes/wifi-bsp.sh` with iperf3 both directions, 1 h on its own (decision 0012, D7), plus the Wi-Fi share of STAB-01 | no hang/oops; throughput recorded against the mainline baseline (RX 267 / TX 302 Mbit/s, finding 0011) | R17 |
| DOD-WIFI-03 | The RF-DRAM coupling is under control | must | STAB-03 in the antenna position given in DOC-02 | STAB-03 passes; DOC-02 has the antenna placement with a photo | finding 0008 |
| DOD-WIFI-04 | Regulatory domain per installation | should | set `country_code` as documented | `iw reg get` shows the chosen country | finding 0012 (human declined a driver default) |
| DOD-BT-01 | Bluetooth (AIC8800 combo) | should | `bluetoothctl` scan and pair a device | device found and paired; no hang | `should` per decision 0012 (D8) |
| DOD-USB-01 | USB-A ports work | must | `lab/testes/usb-vbus.sh` on all 4 ports | each port enumerates a disk; USB 3 ≥ 137 MB/s and USB 2 ≥ 32 MB/s read (mainline baseline, finding 0011) | R17 |
| DOD-USB-02 | USB storage under load | should | fio verify 1 h on a USB 3 disk | 0 I/O errors; dmesg rule | R10 |
| DOD-STOR-01 | microSD root is reliable | must | fio sequential + random read/write with verify, 1 h, on the root card; also part of STAB-01 | 0 verify errors; 0 mmc errors in dmesg; throughput recorded | R10 |
| DOD-NVME-01 | NVMe detected | must (SPEC) | `lspci`, `nvme list` on 20 boots | 20/20 | R1 |
| DOD-NVME-02 | NVMe under load | must (SPEC) | `fio` sequential read/write 24 h | 0 errors in `dmesg` and fio | R1 |
| DOD-THERM-01 | Temperatures readable | must | `lab/testes/ths.sh`; `sensors` | 5 zones, values consistent with the BSP | finding 0010 |
| DOD-THERM-02 | Active cooling / throttling | nice | fan on PL9 PWM, cpufreq passive trips | fan follows the trip points | finding 0009 (no PWM driver, no OPPs upstream) |
| DOD-CPU-01 | All cores online, speed known | should | `nproc`; `/sys/devices/system/cpu`; a short `stress-ng --cpu` bogo-ops run on BSP and mainline | 8 cores online; mainline/BSP ratio recorded in DOC-02 (no cpufreq yet) | R8, R17 |
| DOD-RTC-01 | Clock across power loss | should | `hwclock -r`; power off 10 min; boot without network | with a battery: time kept (drift recorded); without: documented, and NTP sets the time | BSP DT has `haoyu,hym8563` (finding 0009 data) |
| DOD-SER-01 | Serial console | must | login on ttyS0 115200 on the trixie entry | login works on every BOOT-02 boot | finding 0013 |
| DOD-GPIO-01 | 40-pin header GPIO | nice | `gpioinfo`; toggle one pin with a loopback | line toggles and reads back | project choice |

### 3.5 Regression suite, upstream and documentation

| ID | Capability | Prio | Test | Pass threshold | Ref |
|---|---|---|---|---|---|
| DOD-REG-01 | One command re-validates a kernel | must | a `trixie` profile of `lab/run.sh` running boot, link, eth, wifi, usb, ths, watchdog and a short memtester; `resultado.json` keyed by DoD id | runs unattended in ≤ 2 h (project choice) and reports pass/fail per DoD id | R3, R5 |
| DOD-REG-02 | Every kernel change is re-validated | should | REG-01 on every change of `base.conf`, `series.txt` or `patches/` | result attached to the PR before merge | R5 |
| DOD-REG-03 | Generic kernel suites | nice | kselftest and LTP subsets (e.g. `timers`, `net`, LTP `syscalls`) on trixie | no failure that also passes on the BSP | R6, R7 |
| DOD-UP-01 | Upstream state is known | must | table in DOC-02: every patch of the release kernel as merged / sent (lore link) / local-only (reason) | complete and matching `manifest.json` | R16 |
| DOD-UP-02 | Contribution sent | must (SPEC) | human sends `Tested-by` or a patch | lore link with a maintainer reply | R1 |
| DOD-UP-03 | The stmmac regression is reported | should | `[PATCH net]` for netdev about `patches/0007` (regression from 1b9707e6f1a9), sent with the human's express authorization (decision 0013) | lore link | finding 0012; R16 |
| DOD-DOC-01 | User guide | must | `docs/` guide: build, make the card, install trixie, update the kernel; a lab run following only the guide (BOOT-01) | BOOT-01 passes with the guide alone | R3, R4 |
| DOD-DOC-02 | Known limitations | must | page listing what does not work or needs care (LAB-only items, eldo1, antenna, no NVMe, no cpufreq/fan, Bluetooth, USB J4 port, out-of-tree Wi-Fi, country) + UP-01 table | reviewed by the manager | R4 (per-board notes) |
| DOD-DOC-03 | Community report | should | Armbian forum post (SPEC M4), drafted by upstream, posted by the human | post link | R1, R3 |

Counts: **27 must, 16 should, 3 nice** (46 criteria).

## 4. Gap matrix (2026-12-06)

No criterion is `met` unless a manager-approved PR or result exists. Branch paths are written as
`<branch>:<path>`.

| ID | Prio | Status | Evidence | Issue |
|---|---|---|---|---|
| DOD-BOOT-01 | must | partial | `lab/prep-trixie.sh` and finding 0013 (`t/31-debian-trixie-root`); the kernel is not built from the repo queue (KERN-01); no user guide | #31 |
| DOD-BOOT-02 | must | partial | 20/20 twice, 0 BOOT0 retries, `dmesg_errors_unknown 0` (`t/20-eth-validation:docs/achados/0012-eth-validation.md`) — on the Radxa root (entry `teste`), not trixie; not manager-approved; issue #10 still open | #20, #10 |
| DOD-BOOT-03 | must | missing | no reboot campaign | #10 |
| DOD-BOOT-04 | should | missing | — | — |
| DOD-BOOT-05 | should | missing | plug power cycles happen at boot, not during writes | — |
| DOD-KERN-01 | must | partial | base pinned (`base.conf`, decision 0003); release kernel built in worktree `t29/consolidated` + `patches-lab/phase4` (`t/29-phase4-review`, PR #30 open) and `patches/0007` on `t/20-eth-validation` | #29 |
| DOD-KERN-02 | must | partial | items known in decisions 0004, 0007 and finding 0011; no single list, no DOC-02 | #29 |
| DOD-KERN-03 | must | missing | finding 0013: kernel and modules copied by hand; `deploy.sh` does not update trixie | #31 |
| DOD-KERN-04 | should | missing | AIC8800 built by hand (`../wt/aic-f4`) | #21 |
| DOD-KERN-05 | should | partial | static checks in finding 0012 (Phase 5) for 9 commits; not on the final queue | #20 |
| DOD-STAB-01 | must | missing | only Ethernet-only soaks so far | — |
| DOD-STAB-02 | must | partial | 600 s bidir OK with `patches/0007`; the fix soak was shortened to 6 h by the human (ends 2026-12-06 ~22:00 -03); the 24 h run is done on the release kernel (finding 0012) | #20 |
| DOD-STAB-03 | must | partial | 0 failures in 3+4 runs with the antenna moved (finding 0008, `mem=2G` and 8 GB); not on the release kernel | #21 |
| DOD-STAB-04 | must | partial | THS works; 62–67 °C under Ethernet load (finding 0012); no CPU-load run on the release kernel | #25 |
| DOD-STAB-05 | should | missing | — | — |
| DOD-STAB-06 | should | partial | E4 reset after 9.0 s (finding 0011, PR #30 not approved); not enabled in the trixie image | #29 |
| DOD-SAFE-01 | must | partial | 37 rails equal to the BSP on the Wi-Fi LAB kernel (finding 0009, PR #24 merged); not re-measured on the release kernel | #22 |
| DOD-ETH-01 | must | partial | 1000/Full on 40/40 boots (finding 0012), not manager-approved, not on trixie | #20 |
| DOD-ETH-02 | must | partial | 938/938 Mbit/s (finding 0012) and 939/939 on trixie (finding 0013, log of 2026-12-06); not manager-approved | #20 |
| DOD-ETH-03 | should | missing | bidir 912/673 Mbit/s vs BSP 931/933: RX at 72 % of the BSP (finding 0012, run M) | #20 |
| DOD-ETH-04 | should | missing | not checked | — |
| DOD-WIFI-01 | must | partial | connects on mainline with the out-of-tree driver (findings 0011, 0012); not on trixie, not in a boot campaign | #21 |
| DOD-WIFI-02 | must | partial | 600 s under load, RX 267 / TX 302 Mbit/s, 0 oops (finding 0011); 120 s regression (finding 0012) | #21, #29 |
| DOD-WIFI-03 | must | partial | cause and workaround found (finding 0008); no documented placement (DOC-02) | #21 |
| DOD-WIFI-04 | should | missing | human decision recorded in finding 0012; no user doc | #20 |
| DOD-BT-01 | should | missing | never loaded (`aic_btusb` blacklisted in every test) | — |
| DOD-USB-01 | must | partial | 4 ports, USB 3 137 MB/s, USB 2 32 MB/s (finding 0011) with LAB workarounds; J4 port 2 SSD contact fault (findings 0009, 0012) | #29 |
| DOD-USB-02 | should | missing | — | — |
| DOD-STOR-01 | must | partial | root on microSD boots and runs (finding 0013); no fio run | — |
| DOD-NVME-01 | must | blocked | no NVMe adapter; PCIe driver does not build on base B (finding 0011) | — |
| DOD-NVME-02 | must | blocked | same | — |
| DOD-THERM-01 | must | partial | THS works (finding 0010, PR #28 approved by the manager 2026-12-01), but on a worktree kernel and the Radxa root, and `sensors` was never run; met after THS + `sensors` on the release kernel under trixie (#54 profile) | #25, #54 |
| DOD-THERM-02 | nice | blocked | no A733 PWM driver, no OPPs upstream (findings 0009, 0010) | — |
| DOD-CPU-01 | should | missing | — | — |
| DOD-RTC-01 | should | missing | no RTC battery fitted (board photos 2026-11-30, `docs/fontes-fotos/frente.jpg`: the 2-pin `RTC` connector is empty, no coin-cell holder on either side); test the "without battery" branch | — |
| DOD-SER-01 | must | partial | autologin on ttyS0 on trixie (finding 0013); PR not reviewed; adapter currently unplugged | #31 |
| DOD-GPIO-01 | nice | missing | — | — |
| DOD-REG-01 | must | partial | `lab/run.sh` + `lab/testes/*` with `resultado.json` exist; no trixie profile, no DoD ids | — |
| DOD-REG-02 | should | missing | — | — |
| DOD-REG-03 | nice | missing | — | — |
| DOD-UP-01 | must | missing | partial lists in `patches/README.md`, decision 0003 and `consolidated-series.txt`; no single table | — |
| DOD-UP-02 | must | partial | stmmac patch sent 2026-12-06 (see UP-03); the maintainer replied that net 686b5f47f8cc already fixes it and ours was withdrawn | #20, #67 |
| DOD-UP-03 | should | partial | `[PATCH net]` sent 2026-12-06 (https://lore.kernel.org/r/20261206201447.29596-1-paulojjj@gmail.com), but it duplicated net 686b5f47f8cc (Maxime Chevallier) and was withdrawn; `series.txt` item 10 is now that upstream fix. The regression is fixed upstream, not reported by us | #20, #67 |
| DOD-DOC-01 | must | missing | finding 0013 is a lab note, not a user guide | — |
| DOD-DOC-02 | must | missing | — | — |
| DOD-DOC-03 | should | missing | — | — |

| Priority | met | partial | missing | blocked | total |
|---|---|---|---|---|---|
| must | 0 | 19 | 6 | 2 | 27 |
| should | 0 | 3 | 13 | 0 | 16 |
| nice | 0 | 0 | 2 | 1 | 3 |
| **total** | **0** | **22** | **21** | **3** | **46** |

## 5. Next steps (ordered)

Order: blockers of `must` criteria first, then risk (what can invalidate other results), then cost.
The coordinator turns them into issues.

| # | Step | Role | Milestone | Moves |
|---|---|---|---|---|
| 1 | Finish the 24 h Ethernet soak with `patches/0007` (running), attach `resultado.json`, open the #20 PR for manager review | `papel:lab` | M3 | STAB-02, ETH-01, ETH-02, BOOT-02 |
| 2 | Make the release kernel reproducible from the repo: move the Phase 4 queue (after the human decides PR #30) and `0007` into `series.txt`/`patches/` or a named LAB profile in `build.sh`; produce one `manifest.json` | `papel:kernel-dev` | M2 | KERN-01, KERN-02, BOOT-01 |
| 3 | Kernel as a `.deb` (`make bindeb-pkg`) with an extlinux hook that keeps a fallback entry; teach `lab/deploy.sh` to install it on the trixie root | `papel:kernel-dev`, then `papel:lab` | M2 | KERN-03, BOOT-01 |
| 4 | Add a `trixie` profile to `lab/run.sh` with results keyed by DoD id; run the 20-boot campaign on the trixie entry (boot, link, eth, wifi, usb, ths, serial) | `papel:lab` | M2 | REG-01, BOOT-02, ETH-01/02, WIFI-01, USB-01, SER-01, THERM-01 |
| 5 | 24 h mixed-load soak (stress-ng + iperf3 bidir + fio + Wi-Fi) with temperature log; needs the serial adapter back for hang evidence (human) | `papel:lab` | M2 | STAB-01, STAB-03, STAB-04, WIFI-02, STOR-01 |
| 6 | Warm-reboot and power-off campaign (`reboot.sh`), with issue #10 data | `papel:lab` | M2 | BOOT-03, BOOT-04, STAB-05 |
| 7 | Upstream state table and the netdev draft for the stmmac regression | `papel:upstream` | M4 | UP-01, UP-03, KERN-02 |
| 8 | User guide and known-limitations page (antenna placement with photo from the human) | `papel:upstream` (docs) | M4 | DOC-01, DOC-02, WIFI-03, WIFI-04 |
| 9 | Re-measure voltages on the release kernel (`retrato.sh`) | `papel:lab` | M2 | SAFE-01 |
| 10 | Small checks: MAC stability, `nproc` + CPU ratio vs BSP, RTC, power-loss test | `papel:lab` | M2 | ETH-04, CPU-01, RTC-01, BOOT-05 |
| 11 | Bidir RX gap (673 vs BSP 933 Mbit/s): compare the BSP GMAC driver | `papel:kernel-dev` | M3 | ETH-03 |
| 12 | DKMS packaging of the AIC8800 driver; Bluetooth test if D8 keeps it in scope | `papel:kernel-dev`, `papel:lab` | M2 | KERN-04, BT-01 |
| 13 | NVMe: needs an adapter (spending money = human gate) and the PCIe driver build on base B | human, then `papel:kernel-dev` | M5 | NVME-01, NVME-02 |

## 6. Release decision

The trixie release is **done** when every `must` is `met` and every `should` is `met` or has an
accepted waiver in `docs/decisoes/`. Decision 0012 waives, for this release only, DOD-NVME-01,
DOD-NVME-02 (no adapter) and DOD-UP-02 (maintainer reply); they stay project goals, and
DOD-UP-01 (upstream state known) still gates. The product role says so on the pinned status issue (#8). Today:
**not done** — 26 of 27 `must` criteria are open (section 4).

## 7. Decisions of the human (first version)

Answered on 2026-12-06: the human accepted every recommendation (decision 0012).

- **D1** DoD v0.1 approved as written (criteria and priority split).
- **D2** NVMe: waiver for the trixie release; it stays a project goal.
- **D3** UP-01 gates; UP-02 (maintainer reply) gets a waiver for the release.
- **D4** Durations and samples kept: 24 h mixed soak, 20 boots / 20 reboots, 100 cycles (`should`),
  20 power cuts (`should`), REG-01 ≤ 2 h.
- **D5** Ethernet: 0 errors; drops ≤ the BSP rate measured with the same test.
- **D6** ETH-03 (bidir ≥ 90 % of the BSP) is a `should`.
- **D7** The out-of-tree AIC8800 driver is acceptable if documented; WIFI-02 runs 1 h on its own,
  plus the 24 h STAB-01.
- **D8** Bluetooth is a `should`.
- **D9** LAB-only items (eldo1 1.075 V, Armbian combo PHY driver, DWC3 workarounds, PM0/PM1) may ship
  if listed in DOC-02.
- **D10** Release on the pinned `sunxi/for-next` base (v7.4-rc1 based); no base change.
- **D11** No RTC battery is fitted (confirmed on the board photos). The date for reconnecting the
  serial adapter is still open (needed before STAB-01).
- **D12** A new label `marco:trixie` tracks the release work.
