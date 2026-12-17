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
| DOD-STAB-02 | Ethernet 24 h soak | must | `lab/testes/eth-soak.sh`, `SOAK_SECONDS=86400 CHUNK=600` (or the same chunk loop inside `soak-mixed.sh`), kernel with the stmmac fix (net 686b5f47f8cc, in the v7.4-rc6 base; it replaced `patches/0007`) | 0 errors; drops ≤ the BSP rate measured with the same test (decision 0012, D5); `carrier_changes` stays at the initial value; GMAC dmesg clean | R1 |
| DOD-STAB-03 | RAM is reliable with the radio on | must | `lab/testes/wifi-memtester.sh` (memtester while Wi-Fi transmits), 3 consecutive runs, plus memtester with the radio off | 0 memtester failures, 0 oops in all runs | R11; finding 0008 (RF coupling into DRAM DQ16/DQ18) |
| DOD-STAB-04 | Temperature stays safe without cpufreq | must | THS zones logged during STAB-01 | no critical-trip shutdown; peak ≤ the BSP peak measured under the same load (decision 0022; finding 0026: 91.3 °C; the CPU-only 83.8 °C of finding 0010 is a reference only) | R17 (finding 0010) |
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
| DOD-WIFI-05 | Wi-Fi throughput close to the link rate | nice | same AP, channel and antenna position; A-B-A against the vendor kernel, N ≥ 5 runs of 20 s per direction, medians, interface packet counters | (i) mainline median TCP RX ≥ 90 % of the vendor median; (ii) median TCP RX ≥ 60 % of the PHY rx bitrate in the same run | decision 0029; finding 0031 |
| DOD-BT-01 | Bluetooth (AIC8800 combo) | should | `bluetoothctl` scan and pair a device | device found and paired; no hang | `should` per decision 0012 (D8) |
| DOD-USB-01 | USB-A ports work | must | `lab/testes/usb-vbus.sh` on all 4 ports, on mainline and on the BSP with the same devices in the same ports, same session | each port enumerates a disk; the USB 3 port links at 5000M; read ≥ 90 % of the BSP read with the same device and port (decision 0020; before it: absolute floors from finding 0011) | R17 |
| DOD-USB-02 | USB storage under load | should | fio verify 1 h on a USB 3 disk | 0 I/O errors; dmesg rule | R10 |
| DOD-STOR-01 | microSD root is reliable | must | fio sequential + random read/write with verify, 1 h, on the root card; also part of STAB-01 | 0 verify errors; 0 mmc errors in dmesg; throughput recorded | R10 |
| DOD-NVME-01 | NVMe detected | must (SPEC) | `lspci`, `nvme list` on 20 boots | 20/20 | R1 |
| DOD-NVME-02 | NVMe under load | must (SPEC) | `fio` sequential read/write 24 h | 0 errors in `dmesg` and fio | R1 |
| DOD-THERM-01 | Temperatures readable | must | `lab/testes/ths.sh`; `sensors` | 5 zones, values consistent with the BSP | finding 0010 |
| DOD-THERM-02 | Active cooling / throttling | nice | fan on PL9 PWM, cpufreq passive trips | fan follows the trip points | finding 0009 (no PWM driver, no OPPs upstream) |
| DOD-CPU-01 | All cores online, speed known | should | `nproc`; `/sys/devices/system/cpu`; `lab/testes/cpu-ratio.sh` (md5 of 1 GiB on one A55 core, cpu0, and one A76 core, cpu7) on BSP and mainline. Product decision 2026-12-08: md5 replaces `stress-ng --cpu` bogo-ops, because a fixed workload timed in seconds gives a ratio that can be compared across kernels, and it was measured on both kernels (#125) | 8 cores online; mainline/BSP ratio recorded in DOC-02 (no cpufreq yet) | R8, R17 |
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

### 3.6 Armbian edge image (M6)

These criteria gate milestone M6 (decision 0021), **not** the trixie release (section 6). The
Armbian board is `radxa-cubie-a7a` (`.csc`, family `sun60iw2`, branch `edge`), merged in
armbian/build #11572.

| ID | Capability | Prio | Test | Pass threshold | Ref |
|---|---|---|---|---|---|
| DOD-ARM-01 | The Armbian image runs on the board | must | `./compile.sh BOARD=radxa-cubie-a7a BRANCH=edge RELEASE=trixie` at a pinned armbian/build commit; image written to the test card only; `lab/run.sh --profile trixie` with the REG-01 tests (boot, link, eth, wifi-link, usb-vbus, ths, watchdog, memtester) on one boot, then 20 cold boots | every REG-01 test PASS; 20/20 boots with the BOOT-02 checks; `resultado.json` records the armbian/build SHA and the kernel version | decision 0021; armbian/build #11572; R5 |
| DOD-ARM-02 | Our fixes reach Armbian | must | finding with a one-to-one diff of the release kernel patches against `patch/kernel/archive/sun60iw2-*` (present / missing / LAB-only), with the existing-fix search of the global rules; then an armbian/build PR with the missing fixes, posted by the human or with their per-post authorization | finding approved by the manager; PR link; LAB-only items (CPU PLL with board voltages, DWC3 register pokes) left out unless they have an upstream path or Armbian already solves them | decision 0021; `CLAUDE.md` rule 2 |
| DOD-ARM-03 | Armbian's own work is tested | should | `Tested-by` (with log) on the armbian/build PRs for this board and family that our lab can run | at least one `Tested-by` comment linked, with the log it cites | decision 0021; R1 |

Counts: **29 must, 17 should, 3 nice** (49 criteria): 27/16/3 for the trixie release plus 2 must
and 1 should for M6.

## 4. Gap matrix (2026-12-11, r10, night campaign and 24 h soak)

No criterion is `met` unless a manager-approved PR or result exists. Logs are `logs/<dir>` in this
repository. Results were taken on the release kernels `7.4.0-rc6-a733bringup-r4+` (repo `cd55a39`) and
`-r6+` (repo `04667ef`, eldo1 0.9 V per decision 0018, HYM8563 RTC patch 0037); the 2026-12-10/11 night campaign and 24 h soak ran on `-r10+` (repo `6a329e3`, the `trixie-rc1` build; finding 0025). Note: the release patch with the human's SoB is 0020 (USB-A DT); the CPU PLL driver is 0035 (LAB-only, decision 0016). Before the release, REG-01 is rerun once on the release tag (REG-02); a `met` that
fails there goes back to `partial`.

**Update 2026-12-14 (not yet re-measured as a whole):** `main` now builds r13 (base v7.4-rc6 +
sunxi/for-next c9700803, decision 0023; Alastair D'Silva's USB 2.0 host v3 instead of profile
0015/0016/0018/0020, finding 0029; LAB 0042). The rows below keep their r6/r10 evidence; REG-01 on the
next release tag re-checks them. Upstream: Tested-by sent for USB 2.0 host v3 and our A733 watchdog
DT node patch sent (#181, #186), both with the human's authorization; no maintainer reply yet.

Short names: *battery* = `logs/20261207-202842-cd55a3940952` (`--profile trixie`, one boot, all
tests; `wifi-bsp` failed on a scan check fixed in #98); *20 boots* =
`logs/20261207-210038-cd55a3940952` (PR #88, 20/20 boots on trixie).

| ID | Prio | Status | Evidence | Issue |
|---|---|---|---|---|
| DOD-BOOT-01 | must | met | r10 on a new partition p5 with `lab/boot01-from-guide.sh` following the guide literally (deploy, `prep-trixie.sh --mkfs --release`): first boot reached login, 0 BOOT0 retries, no autologin, kernel r10, root p5 (`docs/achados/dados-boot01-20261209/`, #163). Build: tag `trixie-rc1` (main 8815f98) built clean in CI (run 48373283802, `PROFILE=release`); `compare-manifest` against the installed `out-r10` = `kern01_same_kernel PASS` (same base, config sha256, kernel tree f9eae4b, 125 patches) (`docs/achados/dados-boot01-20261209/``BUILD-STEP.md`, `kern01-trixie-rc1-vs-r10.txt`) | #52, #163 |
| DOD-BOOT-02 | must | met | *20 boots*: 20/20, `DOD-BOOT-02 pass` in `resultado.json` (PR #88) | #54 |
| DOD-BOOT-03 | must | met | r10: 20/20 warm reboots with the BOOT-02 checks, `boot0_first_try` PASS (`logs/20261209-140124-reboot-reboot`, copy in `docs/achados/dados-rc-r10/`; harness finding 0019). The run's `resultado.json` says `pass: false` only because reboot 14's `kernel` check failed while naming the right kernel (`-r10+`): the expected-kernel variable was lost on the serial command; every other check of that reboot PASS | #43, #160 |
| DOD-BOOT-04 | should | met | r10: 5/5 power-off then plug power-on, `poweroff_ok` PASS, per-boot checks (`root_fs_clean`, `failed_units`, `system_running`) PASS on power-ons 2-5; on power-on 1 the check command lost a character on the serial line (`/root/733-testes/boot-check.sh`) and did not run, but `serial.log` shows no `EXT4-fs (mmcblk0p4): recovery complete` after any of the 5 power-downs (the only one is on the initial power cycle, after the previous run's power cut) (`logs/20261209-141258-reboot-poweroff`, `docs/achados/dados-rc-r10/`) | #43, #160 |
| DOD-BOOT-05 | should | met | 20 hard power cuts on r10 after 16-59 s of fio writes (`lab/run-powercut.sh`): 20/20 boots reach login, no EXT4-fs error, fio verify PASS on 3-14 files closed before each cut (finding 0025) | #59 |
| DOD-KERN-01 | must | met | CI clean release build, run 47995245991: base, 121 patch subjects, config hash and tree hash `d73d7293` identical to the r6 board manifest; the lab job of the same run passed (#130, #131) | #52 |
| DOD-KERN-02 | must | met | every one of the 121 r6 patches (56 vendor + 22 series + 6 `patches/` + 37 profile) matches a row in `profiles/release/README.md`/`docs/limitations.md` with its decision or finding ([#56 check](https://github.com/paulojjj/sun60i-a733-bringup/issues/56#issuecomment-7507633973); #119, #122) | #56 |
| DOD-KERN-03 | must | met | `.deb` + extlinux hook (#73); on r6 `kern_entries`, `apt remove` and fallback boot PASS (`logs/20261208-022532-04667ef60d33`, `logs/20261208-022718-fallback`, PR #121) | #53 |
| DOD-KERN-04 | should | met (waiver) | waiver decision 0018: the prebuilt `aic8800-usb-modules` package per kernel replaces DKMS (#83, guide §5 #110); installed with r4, r5, r6 and `wifi-link` PASS on each | #61 |
| DOD-KERN-05 | should | met | `checkpatch.pl --strict` on the 12 upstream-bound patches: clean except `BAD_SIGN_OFF` on `Assisted-by` (expected, decision 0009; 0002 is Andre's code); `dtbs_check`: no warning from upstream-bound patches (`docs/achados/dados-kern05-20261208/`, #136, #137) | #20 |
| DOD-STAB-01 | must | met | 24 h soak-mixed on r10 (trixie-rc1 build): 144/144 iperf chunks, no oops/panic/lockup, stress_ng PASS, fio verify 1203 card / 25 USB loops with 0 errors, temperatures logged (finding 0025, `docs/achados/dados-0025/soak/`) | #55 |
| DOD-STAB-02 | must | met | Ethernet share of the 24 h soak on r10 (`soak-mixed.sh` runs the same `eth-soak.sh` chunk loop, under full load, on r10, whose v7.4-rc6 base contains the stmmac fix net 686b5f47f8cc that replaced `patches/0007`): 144 x 600 s iperf3 --bidir chunks, error/drop counters PASS, carrier_changes unchanged, GMAC dmesg clean; 0 drops, so no BSP drop-rate comparison is needed; min 551 tx / 669 rx Mbit/s under full CPU load (finding 0025) | #55 |
| DOD-STAB-03 | must | met | r7: 3 × `wifi-memtester` PASS (`logs/20261208-162512-seguro-wifi-memtester`, `logs/20261208-164132-seguro-wifi-memtester`, `logs/20261208-165851-seguro-wifi-memtester`) and radio-off memtester PASS (`logs/20261208-171459-2039efc198a2`); 0 failures, 0 oops | #55 |
| DOD-STAB-04 | must | met | 24 h soak on r10: no critical-trip shutdown, peak 90.6 °C (finding 0025) ≤ BSP peak under the same mixed load 91.3 °C, which also hung after ~80 min (finding 0026, decision 0022) | #55 |
| DOD-STAB-05 | should | met | r13 (2026-12-14): 100 alternating cycles, reboot sent over SSH (`REBOOT_VIA=ssh`): 100/100 reach login, 0 missing BOOT0, 0 retries, 0 lost commands; BOOT-02 checks recorded on 97 (3 timed out on the serial console, harness), all PASS except the ext4 journal replay on 48 power-cut boots (accepted as on r10, no EXT4 error). Earlier r10: 97/100 (3 commands lost on the serial shell). Finding 0030, PR #190 (manager: met with this caveat) | #43 |
| DOD-STAB-06 | should | met | `watchdog` reset PASS (*battery*); `RuntimeWatchdogSec=15s` in the image, `watchdog_systemd` PASS (`logs/20261208-002725-cd55a3940952`, PR #105) | #104 |
| DOD-SAFE-01 | must | met | r7 (2039efc) eldo1 back to the factory 1.075 V (decision 0019): `eldo1_read PASS 1075 mV`, every AXP318W voltage = BSP, differences on/off only and explained (finding 0009, `logs/20261208-100221-2039efc198a2`); CPU rail follows the LAB DVFS (decision 0016) | #58 |
| DOD-ETH-01 | must | met | *20 boots*: `DOD-ETH-01 pass` | #54 |
| DOD-ETH-02 | must | met | *battery*: `eth` PASS, `DOD-ETH-02 pass` | #54 |
| DOD-ETH-03 | should | met | 600 s `iperf3 --bidir` on r6: TX 915 / RX 912 Mbit/s = 98 %/98 % of the BSP 931/933 (`logs/20261208-033102-04667ef60d33`, #140) | #60 |
| DOD-ETH-04 | should | met | r10: same MAC on 56/56 boots of the 60-boot campaign (`docs/achados/dados-0021/` (r10 runs `20261209-1206*`..`1333*`, finding 0021)); r7 19/20 with one unreadable boot (`logs/20261208-185841-2039efc198a2`) | #59 |
| DOD-WIFI-01 | must | met | r10 (LAB 0041, #155 fixed): 60-boot campaign, `wlan0` present, associated on 5 GHz with IPv4 on 56/56 boots read; HCRST 0.2 ms on 55/55, 0 × -110; 4 boots lost to the harness (#159, fixed), so the sample is 56 ≥ 20 (`docs/achados/dados-0021/` (r10 runs `20261209-1206*`..`1333*`, finding 0021)) | #54, #155, #160 |
| DOD-WIFI-02 | must | met | 1 h on its own on r7 (RX 161 / TX 276 Mbit/s) and r10 (RX ~230 / TX ~250, finding 0022); Wi-Fi share of the 24 h soak on r10: no hang/oops, wifi_link PASS, 48 Mbit/s average over 24 h (finding 0025) | #55 |
| DOD-WIFI-03 | must | met | STAB-03 passed on r7 with the antenna in the position photographed in DOC-02 and the guide (#146) | #57 |
| DOD-WIFI-04 | should | met | LAB driver patch `patches-lab/aic8800/0002` makes `country_code` effective; `iw reg get` shows the chosen country (BR) (`logs/20261208-040119-04667ef60d33`, #141); guide updated | #57 |
| DOD-WIFI-05 | nice | partial | (i) met: r13 TCP RX overlaps the vendor kernel (finding 0031); (ii) missing: single-stream TCP RX ~46 % of the PHY rate (165 of 360 Mbit/s, channel 144); the link delivers ~300 Mbit/s UDP, 4 streams ~210; no driver change beat the noise (finding 0032) | #195 |
| DOD-BT-01 | should | met (waiver) | `hci0` up, scan finds 9-10 devices (`logs/20261208-001720-cd55a3940952`, `logs/20261208-005619-ee6393f031b4`, #103); pairing waived by decision 0018 and listed in DOC-02 | #61 |
| DOD-USB-01 | must | met | r7 vs BSP, same devices and ports, same session (decision 0020): 4 disks, USB 3 port at 5000M, reads 109–125 % of the BSP (SSD 207 vs 165 MB/s) (finding 0018, `logs/20261208-134201-2039efc198a2`, `logs/20261208-134350-seguro-usb-vbus`) | #54 |
| DOD-USB-02 | should | met | 1 h fio verify on the USB 3.0 stick at 5000M on r10: 4 cycles, 0 verify errors, 0 USB/SCSI errors (finding 0025) | — |
| DOD-STOR-01 | must | met | r7: `fio-sd` verify 1 h, 14 cycles, 0 verify errors, no mmc error (`logs/20261208-172842-2039efc198a2`; the xhci -110 of that boot is a USB issue, see WIFI-01) | #55 |
| DOD-NVME-01 | must | blocked | waived for this release (decision 0012, D2); no adapter, PCIe off | #62 |
| DOD-NVME-02 | must | blocked | same | #62 |
| DOD-THERM-01 | must | met | 5 THS zones + `sensors` on r6, idle 44.5-45.9 °C (#118); same-night BSP idle 45.9-47.7 °C, within ~2 °C (#129, finding 0010) | #54 |
| DOD-THERM-02 | nice | blocked | needs an A733 PWM driver: the sun20i/sun8i PWM series (v13) is not merged; a BSP port is a human gate | #111 |
| DOD-CPU-01 | should | met | 8 cores online; md5 1 GiB BSP 5.08/3.64 s vs r6 4.86/2.78 s (#125, method per section 3); ratio in DOC-02 (`docs/limitations.md`, #122) | #59 |
| DOD-RTC-01 | should | met | No battery fitted. Deviations: the board had network at boot, and `hwclock` is not in the trixie image (the safe kernel could not read `/dev/rtc0`). After 10 min powered off the clock was 12 min behind at login (restored from the last saved time); timesyncd set it by NTP within 2 min (finding 0025); HYM8563 `rtc0` and `rtc_rw` as before (PR #109) | #106 |
| DOD-SER-01 | must | met | *20 boots*: `DOD-SER-01 pass` (lab image); the user image has no autologin (#91) | #54 |
| DOD-GPIO-01 | nice | missing | — | — |
| DOD-REG-01 | must | met | r10: one unattended `--profile trixie` run, 18 tests, `pass: true`, 1938 s (≤ 2 h) (`logs/20261209-141731-6a329e39a779`, `docs/achados/dados-rc-r10/`) | #54, #160 |
| DOD-REG-02 | should | met (waiver) | waiver decision 0027 (per decision 0024): the full REG-01 battery runs on every release tag (and on request), not on every kernel PR; the PR lab job builds and boots (#71, #90, #132, #133) | #54 |
| DOD-REG-03 | nice | missing | — | — |
| DOD-UP-01 | must | met | `docs/upstream-state.md` matches the r6 `manifest.json` one to one: 121 patches, each merged/sent/local-only ([#56 check](https://github.com/paulojjj/sun60i-a733-bringup/issues/56#issuecomment-7507633973); #65, #79, #96, #119) | #56 |
| DOD-UP-02 | must | partial | waived for this release (D3); stmmac patch withdrawn as a duplicate of net 686b5f47f8cc. 2026-12-14: Tested-by on USB 2.0 host v3 (`<20261214212513.6929-1-paulojjj@gmail.com>`) and watchdog DT node patch (`<20261214221138.17409-1-paulojjj@gmail.com>`) sent; met when a maintainer replies | #67, #181, #186 |
| DOD-UP-03 | should | met (waiver) | waiver decision 0027: our `[PATCH net]` (sent, withdrawn) duplicated net 686b5f47f8cc, in mainline since v7.4-rc4 and in our base; upstream work continues under M7 (#181, #186) | #67 |
| DOD-DOC-01 | must | met | BOOT-01 passed with the guide alone (guide `d8faddf`, `docs/achados/dados-boot01-20261209/`) | #57, #163 |
| DOD-DOC-02 | must | met | `docs/limitations.md`, manager-approved with #160: every item of the criterion plus LAB 0038-0041 (#155 fix), the xhci timeout, the Wi-Fi RX gap and finding 0019; UP-01 table referenced | #57, #160 |
| DOD-DOC-03 | should | met | posted by the human from draft 0007: [Armbian forum topic 63529](https://forum.armbian.com/topic/63529-radxa-cubie-a7a-allwinner-a733-on-a-mainline-based-74-kernel-status-report/); public since 2026-12-15 (moderation done; HTTP 200, post 245727) | #57 |
| DOD-ARM-01 | must (M6) | partial | Armbian trixie edge `7.3.8-edge-sun60iw2` (armbian/build 91816c9, user-built minimal image) booted from p6 through our vendor U-Boot (extlinux entry `armbian`): Ethernet link, IPv6, Wi-Fi scan, Bluetooth, USB 2/3 and thermal work; DHCPv4 missed on the first boot, then 4/4 cold boots got a lease 2.5-3.0 s after carrier (cause of the first miss not logged); ~90 s initramfs delay on every boot from the USB 3 SD600Q; no cpufreq (expected, our CPU PLL is LAB-only, decision 0021) (finding 0023, `docs/achados/dados-0023/`, #167). REG-01 battery run (`resultado.json` with armbian/build SHA 91816c9): eth, link, mac, bt, wifi-link, usb-vbus, memtester, cpu-ratio pass; fails are config or tool gaps (dmesg allowlist: SSD cache and DRM/TCON clock lines; no cpufreq; rtc0 is sun6i-rtc; systemd watchdog off; no lm-sensors). 20/20 cold boots reached login with Ethernet and Wi-Fi links up; every boot fails only `dmesg_unknown` (finding 0024, `docs/achados/dados-0024/`, #169). Missing: the full image with Armbian's own U-Boot/TF-A (second card, human gate) | #167, #169 |
| DOD-ARM-02 | must (M6) | missing | — | — |
| DOD-ARM-03 | should (M6) | missing | — | — |

| Priority | met | partial | missing | blocked | total |
|---|---|---|---|---|---|
| must | 24 | 1 | 0 | 2 | 27 |
| should | 16 | 0 | 0 | 0 | 16 |
| nice | 0 | 1 | 2 | 1 | 4 |
| **total** | **40** | **2** | **2** | **3** | **47** |
| M6 (must 2, should 1) | 0 | 1 | 2 | 0 | 3 |

Waiver convention: a `should` with an accepted waiver in `docs/decisoes/` is written `met (waiver)`
and counted as `met` (KERN-04, BT-01: decision 0018; SAFE-01: the two voltage differences are
human decisions 0016 and 0018). The release waivers of decision 0012 keep the
row's measured status and say "waived" in the evidence (NVME-01, NVME-02 `blocked`; UP-02 `partial`).

## 5. Next steps (ordered)

Order: blockers of `must` criteria first, then risk (what can invalidate other results), then cost.
The coordinator turns them into issues. On 2026-12-08 the human paused test campaigns ("implement
first, test later"); steps marked *test* wait for the human to allow tests again.

| # | Step | Role | Milestone | Moves |
|---|---|---|---|---|
| 1 | M6: Armbian edge image built and booted from p6 (findings 0023, 0024; ARM-01 partial); further M6 work postponed by the human (2026-12-10) | `papel:lab` | M6 | ARM-01 (partial) |
| 2 | [H] full Armbian image on a second card (their U-Boot/TF-A); writing other boot media is a human gate | `papel:lab` | M6 | ARM-01 |
| 3 | PR lab job runs the REG-01 battery; [H] branch protection | `papel:lab`, human | M2 | REG-02 |
| 4 | STAB-05: fix the lost `systemctl reboot` on the serial shell (send it over SSH) and rerun the 100 cycles (half of them are cold power cycles through the plug; the human allowed it on 2026-12-14) | `papel:lab` | M2 | STAB-05 |
| 5 | [H] community report; armbian/build PR and Tested-by posts (each with authorization) | human | M4, M6 | DOC-03, ARM-02, ARM-03 |
| 6 | NVMe (deferred by the human) | human, then `papel:kernel-dev` | M5 | NVME-01, NVME-02 |

## 6. Release decision

The trixie release is **done** when every `must` is `met` and every `should` is `met` or has an
accepted waiver in `docs/decisoes/`. Decision 0012 waives, for this release only, DOD-NVME-01,
DOD-NVME-02 (no adapter) and DOD-UP-02 (maintainer reply); they stay project goals, and
DOD-UP-01 (upstream state known) still gates. The product role says so on the pinned status issue (#8). On
2026-12-11 (tag `trixie-rc1` = r10) it was **not done yet**; since 2026-12-15 the rule is satisfied,
see "Release declaration" below. Every `must` is `met` (24 of 27) or waived
(NVME-01, NVME-02, UP-02); STAB-04 is met under decision 0022. Four `should` were open on 2026-12-11:
REG-02 (partial), UP-03 (partial), STAB-05 (partial, 97/100; met on r13 on 2026-12-14, finding 0030) and DOC-03 (missing); each needs
`met` or an accepted waiver. M6 (DOD-ARM-*) is tracked separately and does not gate this release.

### Release declaration (2026-12-15)

**The trixie release rule is satisfied.** All 27 trixie `must` criteria are `met` (24) or waived
(NVME-01, NVME-02, UP-02: decision 0012); all 16 `should` are `met`, three of them by waiver
(KERN-04, BT-01: decision 0018; REG-02 and UP-03: decision 0027). STAB-05 (r13, finding 0030) and
DOC-03 (Armbian forum topic 63529, public since 2026-12-15) closed the last open `should` items.
DOD-WIFI-05 (`nice`) and the other `nice` items (THERM-02, GPIO-01, REG-03) do not gate.

- **Release candidate (2026-12-17):** tag `trixie-rc3` (`main` 504060a = rc2 + findings 0034–0036; CI
  release build, kernel tree f904a48b). Full REG-01 battery on that build: 64 PASS, 0 FAIL, with
  software reboots only and no plug use (finding 0037). Upgrading from rc2 needs the purge-first step
  of the guide §5 (same kernel release on a FAT `/boot`).
- **Previous candidate:** tag `trixie-rc2` (`main` 7486b9c, repo-built `profile: release`, 138 patches;
  not byte-identical to the hand-assembled r13). The condition "full REG-01 battery on the final tag"
  is met (finding 0033): the battery failed only `wifi-link`/`wifi-bsp` (the AP moved to channel 144,
  which trixie's NetworkManager 1.52.1 does not know; r13 fails the same) and `usb-vbus` (disks out of
  the ports); after the profile workaround and the disks back, both pass on the same build
  (2026-12-16). `trixie-rc1` (r10, `main` 8815f98) holds the section 4 evidence.
- **Waived:** NVMe/PCIe (NVME-01, NVME-02), maintainer reply (UP-02), per-PR REG-01 (REG-02), the
  stmmac `[PATCH net]` (UP-03, duplicate of net 686b5f47f8cc), DKMS (KERN-04), Bluetooth pairing (BT-01).
- **Known-limited (listed in `docs/limitations.md`):** LAB-only patches (CPU PLL/DVFS, DWC3 pokes), no
  cpufreq or fan control, out-of-tree AIC8800 Wi-Fi with its RX gap and RF-DRAM antenna placement, no
  RTC battery, USB J4 port and xhci timeout, no autologin in the user image.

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
