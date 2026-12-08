# Finding 0015: bidirectional RX gap on mainline, code and data analysis (issue #60)

Date: 2026-12-07. Role: kernel-dev. **Code reading and existing data only**: no board access, no
build. Every hypothesis below still needs a lab run before it counts (CLAUDE.md rule 1).

Trees read:

- mainline as tested in run N: `../wt/f4`, branch `t20/maxime-fix`, HEAD `d7e8918c35` (Maxime's
  "Clear DMA errors for multi-channel interrupts" on the consolidated tree, kernel `out-f4f`,
  `7.4.0-rc1-a733lockup+`); stmmac in `drivers/net/ethernet/stmicro/stmmac/`;
- `net/main` (`6902a2bb70`, shallow since 2026-11-12) for newer stmmac commits;
- BSP glue: `../wt/bsp-src/allwinner-bsp/drivers/stmmac/dwmac-sunxi.c` (sunxi_stmmac 0.3.2 over
  stock 5.15.147 stmmac).

## The gap

| kernel / root | `iperf3 --bidir` TX / RX (Mbit/s) | source |
|---|---|---|
| BSP 5.15.147, Radxa Debian 11 root (p3) | 931 / 933 (30 min) | finding 0012, `bsp-vs-mainline-20261206/bsp/` |
| mainline `out-f4` (`a733bringup`, no lockup options), **Radxa Debian 11 root (p3), entry 2** | 906–921 / **920–935** (4 × 600 s) | finding 0012, `soak-24h-paused/chunks.txt` |
| mainline `f4b` (`a733bringup`), soak `freeze-1-wifi-on` (root not recorded in the log; the trixie root did not exist yet, finding 0013) | 906–921 / **917–935** (28 × 600 s, then froze at 4 h 41 min) | finding 0012, `freeze-1-wifi-on/teste-eth-soak.txt` |
| mainline `out-f4d` (RBU/RPS mask), trixie root, entry `trixie-lockup` | 912 / 680 (600 s) | finding 0012, run L |
| mainline `out-f4e` (our withdrawn fix), `trixie-lockup` | 912 / 673 (600 s); 838–911 / 602–713 (10 × 600 s) | finding 0012, run M and 6 h soak |
| mainline `out-f4f` (Maxime's fix), `trixie-lockup` | 906 / 504 (600 s) | finding 0012, run N, `upstream-fix-20261206/` |

**Key observation.** The same mainline stmmac driver, without cpufreq, already reached BSP-level
bidir RX (920–935) on 2026-12-01, when it ran on the **Radxa Debian 11 root** with the plain
`a733bringup` kernel. Every low RX number (504–713) comes from the **`trixie-lockup` entry**: the
Debian 13 minbase root (finding 0013, `lab/prep-trixie.sh:18`) plus the lockup-debug kernel and
command line (`lab/prep-lockup-entry.sh:42`). That run on p3 later froze because of the RBU storm
(finding 0012), but its throughput is valid. So the gap is not in the stmmac data path itself. It
follows something that changed together with the root/entry. The two candidates are where the work
runs (IRQ/softirq CPU) and the debug options.

## What is the same on both kernels (ruled out as the cause)

Checked against the idle register dumps `0012-eth-validation/gmac-regs-20261206/{bsp,mainline}.txt`
(only the registers in finding 0012's diff table differ) and against the code:

| item | BSP | mainline | conclusion |
|---|---|---|---|
| IRQ mode | multi-MSI: `SUNXI_DWMAC_MULTI_MSI` → `multi_msi_en` (`dwmac-sunxi.c:668-676`); `eth0:mac`, `eth0:lpi`, `eth0:tx-0`, `eth0:rx-0` in `/proc/interrupts` (coordinator, BSP read-only SSH, 2026-12-07) | multi-MSI (`dwmac-sun55i.c` match data flags; `eth0:mac/tx-0/rx-0` in run N) | **same** |
| RX/TX queues | 1/1 (MTL queue registers identical) | 1/1 (`sun60i-a733.dtsi:625` `snps,rx-queues-to-use = <1>`) | same |
| RX/TX ring | 512/512 (`ethtool -g`, coordinator) ; `0x112c`/`0x1130` = `0x1ff` | 512/512 (`common.h:62,65`; same registers `0x1ff`) | same |
| RX interrupt watchdog (RIWT) | `0x1138` = `0xa0` | `0x1138` = `0xa0` (`DEF_DMA_RIWT`, `common.h:338`) | **same register**. `ethtool -c` shows 1575 µs on the BSP and 205 µs on mainline only because `stmmac_riwt2usec()` (`stmmac_ethtool.c:769-780`) converts with `clk_get_rate(stmmac_clk)`: 0xa0 × 256 / 26 MHz = 1575 µs (BSP reports `gmac0` at 26 MHz, finding 0004) and 0xa0 × 256 / 200 MHz = 205 µs (mainline). The 1 µs tick register shows the same split (`0x0dc` = `0x19` vs `0xc7`). Setting `rx-usecs 1575` on mainline would write RIWT ≈ 0x4ce, i.e. 7.7× **longer** than the BSP really uses; do not do that. |
| DMA channel control | `0x1100`/`0x1104`/`0x1108` = `0x10000`/`0x80011`/`0x80c01` (PBL 8, OSF, RBSZ 1536) | identical | same |
| MTL mode | RxQ0 RSF (store-and-forward), RQS 8 KiB; TxQ0 TSF | identical except bit 6 of `0xd30` (do not drop TCP/IP checksum-error frames) | store-and-forward on both; bit 6 only matters for bad frames |
| AXI / burst | `0x1004` `0x8f0f08ff` | `0x0f0f08ff` (only `EN_LPI`) | tested in finding 0012 (`snps,lpi_en`, run F burst/OSR): no effect |
| split header | disabled (`SUNXI_DWMAC_SPH_DISABLE`) | disabled (`STMMAC_FLAG_SPH_DISABLE`) | same |
| DMA address width | 32 bit (`dwmac-sunxi.c` `host_dma_width`/`addr64 = 32`) | 32 bit (`dwmac-sun55i.c:210`) | same (both 8 GiB, see H6) |
| flow control / EEE | link "flow control off"; EEE not supported | pause off tested (finding 0012): no change | ruled out |

`net/main` check (global rule): `git log HEAD..net/main -- drivers/net/ethernet/stmicro/stmmac/`
lists 25 commits. Only `686b5f47f8` (already applied as `d7e8918c35`) touches the interrupt path.
The rest are correctness fixes: XDP/XSK RX, `771beab0f2` uninitialized `axi_blen` (does not apply
here, the DT sets `snps,blen`), `ece404eac2`, `26219e9402` saved RX state, EST/PTP, and dwmac1000
checksum. **None changes RX refill, NAPI, coalescing, IRQ affinity or page_pool sizing.** Lore
(Jan Petrous's "Support multi-channel IRQs in stmmac platform drivers" v6,
`20260225-dwmac_multi_irq-v6-0-245bf1d7110c@oss.nxp.com`, and the 2021 affinity hint commit
8deec94c6040) has nothing that fixes queue-0 IRQ placement on a single-queue MAC.

## Hypotheses, ranked

### H1 (high): all GMAC interrupts and both NAPI contexts run on CPU0, a little core shared with iperf3

**Evidence.**

- Mainline pins the per-queue vectors with `irq_set_affinity_hint(irq, cpumask_of(i % num_online_cpus()))`
  (`stmmac_main.c:3998-3999` RX, `4022-4023` TX; from 8deec94c6040). With one queue, `rx-0` and `tx-0`
  go to **CPU0**. `eth0:mac` stays on the default (CPU0). Run N `saida.txt`: 395 / 501596 / 232055
  interrupts, **all in the CPU0 column**.
- CPU0 is a Cortex-A55 (cpu0-5 max 1794 MHz, cpu6-7 A76 max 2002 MHz; `sun60i-a733.dtsi`: cpu6/cpu7 are `arm,cortex-a76`; frequencies from BSP cpufreq, issue #60 comment of 2026-12-07).
- BSP: `rx-0` counts are on **CPU7** (39666 vs 58 on CPU0) and `tx-0` on **CPU5** (BSP `/proc/interrupts`, issue #60 comment of 2026-12-07,
  2026-12-07). The 5.15 driver sets the same CPU0 hint, so something in userspace moved them.
  That is most likely `irqbalance` on the Radxa Debian 11 root (**not verified**). The trixie root is
  `--variant=minbase` with a fixed package list that has no irqbalance (`lab/prep-trixie.sh:18,38`).
- The one mainline run with BSP-level RX used the Radxa root (table above).
- Mainline RX-only already needs CPU0 at 96 % busy, 51 % softirq, for 938 Mbit/s (finding 0007,
  `11-rxperf-teste-rxperf.txt`, `rx_base`). Bidir adds TX completions, ACK processing and the iperf3
  sender on the same core.
- Run N signature of a saturated core: **387 RX IRQ/s** (232055 / 600 s) against 22.5k/s in
  RX-only. NAPI almost never completes, so softirq polls without pause and gets pushed to
  ksoftirqd, where it competes with the iperf3 threads. When it falls behind by more than one ring
  (512 descriptors ≈ 6 ms at line rate), the ring runs dry: `rx_buf_unav_irq` 395 in 600 s.
  Refill only happens at the end of each `stmmac_rx()` poll (`stmmac_main.c:6104` →
  `stmmac_rx_refill()` `:5159`), so refill latency is CPU0 scheduling latency.
- The freeze history fits too: with the `a733bringup` kernel at ~934 RX the RBU storm took
  4 h 41 min to trigger (`freeze-1-wifi-on`). On `trixie-lockup` it triggered in under 60 s
  (finding 0012, runs D-K). RBU needs a starved RX ring.

**Test (one boot, `out-f4f`, entry `trixie-lockup`, ~5 min, sysfs only).** Run A then B on the
same boot:

```sh
RX=$(awk -F: '/eth0:rx-0/{gsub(/ /,"",$1);print $1}' /proc/interrupts)
TX=$(awk -F: '/eth0:tx-0/{gsub(/ /,"",$1);print $1}' /proc/interrupts)
MAC=$(awk -F: '/eth0:mac/{gsub(/ /,"",$1);print $1}' /proc/interrupts)
snap() { grep eth0 /proc/interrupts | tr -s ' ' | cut -c1-90; grep '^cpu[0-9]' /proc/stat;
         ethtool -S eth0 | grep -E 'rx_buf_unav_irq|rx_process_stopped_irq'; }
# A: control (default placement, everything on CPU0)
snap; iperf3 -c 10.1.50.102 --bidir -t 120 -f m | tail -4; snap
# B: BSP-like placement: rx-0 + mac on CPU7 (A76), tx-0 on CPU5
echo 80 > /proc/irq/$RX/smp_affinity; echo 80 > /proc/irq/$MAC/smp_affinity
echo 20 > /proc/irq/$TX/smp_affinity; cat /proc/irq/$RX/smp_affinity_list /proc/irq/$TX/smp_affinity_list
snap; iperf3 -c 10.1.50.102 --bidir -t 120 -f m | tail -4; snap
```

**Expected:** A ≈ 500–700 RX with RBU > 0. B: RX ≥ 900 (≥ 90 % of 933), `rx_buf_unav_irq` delta
≈ 0, and the `rx-0` count growing in the CPU7 column. If B helps only partly, add run C, identical
to B plus `iperf3 ... -A 2`, so iperf3 is kept off CPU5/CPU7.

Also run **T0 (read-only, BSP safe kernel)** to confirm the mechanism:
`systemctl is-active irqbalance; pgrep -a irqbalance; for i in $(awk -F: '/eth0/{print $1}' /proc/interrupts); do echo $i $(cat /proc/irq/$i/smp_affinity_list); done; iperf3 --version`.

**If confirmed**, the fix is userspace, not a kernel patch: install `irqbalance` on the trixie root
(`lab/prep-trixie.sh` PKGS), or add a udev/systemd unit that sets the affinity. That gives the same
setup as the BSP image, and the release notes (DOD-DOC-02) should mention it. Whether stmmac should
spread single-queue vectors differently is a netdev discussion. It is not a bug fix, and the upstream
duplicate check must be redone before anything is proposed.

### H2 (medium, multiplier of H1): no cpufreq on mainline, cores stay at the boot frequency

**Evidence.** Mainline has no CPU PLL in `ccu-sun60i-a733.c` and no OPP table in
`sun60i-a733.dtsi`, so `/sys/devices/system/cpu/cpufreq/` is absent (finding 0007; finding 0006
"Risks"). The BSP scales cpu0-5 up to 1794 MHz and cpu6-7 up to 2002 MHz (coordinator). Nobody
has measured the mainline clock. Against: mainline on the Radxa root reached 920–935 without
cpufreq. That makes H2 a multiplier of H1 (a slower CPU0 saturates sooner), not the root cause.

**Test (no register address needed).** Time the same fixed loop pinned to cpu0 and cpu7 on both
kernels. On the BSP, first set `echo performance > /sys/devices/system/cpu/cpufreq/policy*/scaling_governor`
(BSP only, it is a sysfs knob and not a regulator change; the kernel picks the OPP voltage itself)
and read `scaling_cur_freq`:

```sh
for c in 0 7; do /usr/bin/time -f "cpu$c %e s" taskset -c $c sh -c 'i=0; while [ $i -lt 3000000 ]; do i=$((i+1)); done'; done
```

The mainline frequency is about `f_BSP × t_BSP / t_mainline` per core type. `/bin/sh` is dash on
both roots, but the versions differ, so treat the result as a ±10 % estimate. If `linux-perf` can
be installed on trixie, `perf stat -e cycles,task-clock taskset -c 0 <loop>` gives the clock
directly. **Expected:** mainline below the BSP maximum, so even with H1 fixed it has less headroom.
The real fix (A733 CPU PLL + OPPs + cpufreq) is a separate upstream topic with a voltage component
(CPU regulators), so it needs a human decision. It is out of scope for #60.

### H3 (medium-low): debug kernel and command line of the `trixie-lockup` entry

**Evidence.** All low runs used `out-f4d/e/f`, with `CONFIG_ARM64_PSEUDO_NMI=y` (the only config
difference from `out-f4`, `../wt/out-f4f/config`) and `irqchip.gicv3_pseudo_nmi=1 nmi_watchdog=1
loglevel=8 ignore_loglevel` with the console on ttyS0 at 115200 (`lab/prep-lockup-entry.sh:42`,
run N `uname.txt`). With pseudo-NMI, every `local_irq_*` is a GIC PMR write, plus a barrier on
GICs that need PMR synchronisation. That costs something on the softirq-heavy path. Any printk
during the run is written synchronously to the UART. Expected effect: a few percent, not 30–45 %.

**Test.** Boot the same `out-f4f` Image on the plain `trixie` entry (no lockup options, the pseudo-NMI
code stays inactive without the command-line flag) and repeat run A of H1 (120 s). **Expected:**
RX changes by less than ~10 %. If it moves a lot, H3 is larger than estimated. Run this only after
H1, because it needs a kernel swap on an entry.

### H4 (low): iperf3 version and process layout differ between the roots

**Evidence.** The board ran iperf 3.9 on the Radxa root (finding 0012, header: a single thread for
both directions). Trixie ships 3.18, which runs one thread per stream (`--bidir` = 2 threads), and
the scheduler may place one of them on CPU0 next to the softirq. This interacts with H1, so it
matters only if H1 run B does not reach ≥ 900. **Test:** run C of H1 (`-A`), and
`ps -eLo pid,tid,psr,pcpu,comm | grep iperf3` during the run.

### H5 (low): TX coalescing timer 5 ms on mainline vs 1 ms on the BSP

**Evidence.** Mainline `STMMAC_COAL_TX_TIMER 5000` (`common.h:340`, `stmmac_main.c:3445`); BSP
`ethtool -c` tx-usecs 1000, tx-frames 25 on both (`common.h:343`). This is a software hrtimer, so
the numbers are real µs. TX completion latency affects how fast skbs and pages are freed, not RX
refill directly. **Test:** `ethtool -C eth0 tx-usecs 1000`, then a 120 s bidir. **Expected:** under
5 % change. Try it only after H1.

### H6 (low, mitigation only): ring depth and 32-bit DMA bouncing

- RX ring 512 on both. `ethtool -G eth0 rx 1024` (maximum 1024) doubles the time CPU0 can fall
  behind before RBU. Expected: fewer `rx_buf_unav_irq`, maybe some RX gain on the A layout. It hides
  H1 instead of fixing it.
- Both kernels use 32-bit DMA on 8 GiB. RX pages come from page_pool with `GFP_DMA32`
  (`stmmac_main.c:5165-5166`), so they are not bounced. TX skbs above 4 GiB go through swiotlb on
  both kernels. That costs CPU on the shared core, but the BSP pays it too. Cheap check during run
  A: `cat /sys/kernel/debug/swiotlb/io_tlb_used /sys/kernel/debug/swiotlb/io_tlb_used_hiwater`.

## Recommended order for the lab

1. **T0** (BSP, read-only, 1 min): who moved the BSP IRQs.
2. **H1 A/B** (`out-f4f`, `trixie-lockup`, one boot, 2 × 120 s; add C if B < 900).
3. H2 frequency estimate (both kernels, 1 min each, can go in the same boots).
4. Only if H1 does not close the gap: H3 (plain `trixie` entry), then H5/H6 knobs one at a time.

DOD-ETH-03 then needs a 600 s bidir with the chosen placement, ≥ 838/840 Mbit/s
(90 % of 931/933).

## Board result: H1 confirmed (2026-12-07 00:00, run "rx-affinity-60")

Kernel `out-f4f` (`7.4.0-rc1-a733lockup+`, entry `trixie-lockup`, no serial: `lab/run-sem-serial.sh`),
one boot, `irqbalance` not running. Script `0015-eth-rx-bidir/rx-affinity.sh`, log
`0015-eth-rx-bidir/20261206-235326-semserial-rx-affinity-60/`. `iperf3 --bidir -t 300` to the VM.

| Run | eth0 IRQ affinity | TX (Mbit/s) | RX (Mbit/s) | `rx_buf_unav_irq` added |
|---|---|---|---|---|
| A, as booted | mac 0-7, tx-0 **0**, rx-0 **0** | 794 | 749 | 337 |
| B, same boot | rx-0 moved to **7** (A76) | 904 | **920** | **0** |

- B only moved the rx-0 IRQ: `ethtool -C eth0 rx-usecs 1575` was refused (`netlink error: Invalid
  argument`, rx-usecs stayed 205, which is the right value, see above) and the RX ring already was 512.
- In A every eth0 IRQ ran on CPU0, the RX ring ran dry (RBU), and both directions were slower; in B
  RBU stopped and RX matched the BSP (931-933).
- A (749) is higher than run N (504): run N shared the VM with other load; the A/B comparison is on the
  same boot and the same VM state. The VM was building a kernel at nice 19 during part of A.

**Consequence:** the gap is IRQ placement, not the driver. The release image needs the eth0 rx IRQ on a
big core (cpu6/7) from boot: a small systemd unit or udev rule in the trixie image (`prep-trixie.sh`),
or `irqbalance`. Next: put it in the image and re-run the 600 s bidir for DOD-ETH-03.

## Fix validated: NetworkManager dispatcher, 600 s (2026-12-07 00:07, DOD-ETH-03)

`/etc/NetworkManager/dispatcher.d/50-a733-eth-irq` (added to `lab/prep-trixie.sh`; installed on the
lab card's p4 from the safe kernel) puts eth0 rx-0 on cpu7 and tx-0 on cpu6 on every "up" of eth0.
Fresh boot of `trixie-lockup` (`out-f4f`), no manual step: affinity rx-0 = 7, tx-0 = 6;
`iperf3 --bidir -t 600`: **TX 915 / RX 928 Mbit/s**, `rx_buf_unav_irq` 0, `rx_process_stopped_irq`
0, `fatal_bus_error_irq` 0 (BSP: 931-933). Log `0015-eth-rx-bidir/20261207-000644-semserial-eth-irq-fix-600/`.

## Update 2026-12-08: DOD-ETH-03 on the release kernel r6

`lab/testes/eth-soak.sh` with `SOAK_SECONDS=600 CHUNK=600` (one 600 s `iperf3 --bidir` against the VM),
`TEST_TIMEOUT=900 lab/run.sh --profile trixie out eth-soak`, kernel `7.4.0-rc6-a733bringup-r6+` with
the eth0 IRQ dispatcher of the trixie image: `logs/20261208-033102-04667ef60d33`:
**TX 915 / RX 912 Mbit/s**, error counters, link and dmesg PASS, max 76 °C. Against the BSP
baseline 931/933 that is 98 % / 98 %, above the 90 % of DOD-ETH-03.
