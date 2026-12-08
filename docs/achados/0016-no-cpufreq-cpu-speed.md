# 0016 - No cpufreq on mainline: CPUs run at the boot loader's clock (~35-40% slower)

Date: 2026-12-07. Kernel: `7.4.0-rc1-a733bringup-r1+` (release profile, repo 5a64587), trixie.
Compared with the Radxa BSP 5.15.147-10-a733 (safe entry), same board.

## Symptom

`lab/testes/memtester.sh` (8 processes x ~900 MB x3, mask 0x180FF) took 822 s on the release
kernel (`logs/20261207-145106-5a6458734bb5`) and 542 s on the BSP (`logs/20261130-110538-seguro-memtester`).
0 FAILURE in both: the DRAM is fine; the run is slower.

## Cause

The mainline kernel has no cpufreq driver for the A733: `/sys/devices/system/cpu/cpufreq/` is
empty and no devfreq device exists. The CPU clocks stay where the boot loader left them. The BSP has
policy0 (A55, cpu0-5) up to 1794 MHz and policy6 (A76, cpu6-7) up to 2002 MHz (ondemand), and
devfreq `a020000.dmcfreq` (DRAM) at 1800 MHz.

Measurement (same script on both kernels; BSP with governor `performance`):

| test | BSP (max) | mainline | ratio |
|---|---|---|---|
| `head -c 1G /dev/zero \| taskset -c 0 md5sum` (A55) | 5.10 s | 8.30 s | 1.63 |
| same, `taskset -c 7` (A76) | 3.64 s | 5.26 s | 1.45 |
| python `bytes()` copy of 512 MiB x4 | 1.37 s | 1.94 s | 1.42 |

If the work scales with the clock, the mainline CPUs run at about 1794/1.63 = ~1.10 GHz (A55) and
2002/1.45 = ~1.38 GHz (A76). These are estimates from the ratios, not a clock read-out.

## Impact

- Not a stability problem; every DoD test passes. Throughput-bound work is ~30-40% slower
  (Ethernet still reaches 938/938 Mbit/s).
- Lab: tests with a fixed time limit must allow for it (memtester got `MEMT_TIMEOUT`, PR #87).

## Next step

CPU DVFS needs the CPU PLL/mux clocks in the A733 CCU, an OPP table and the regulator (PMIC) for
the CPU rails. That touches voltages (human gate) and is upstream work: before anything, search
linux-sunxi/lore and linux-next for A733 (sun60i) CPU clock/cpufreq series (global rule: search for
an existing fix first). Tracked in #89.

## Update 2026-12-07: fixed in the LAB release kernel (#89, PRs #94, #95)

LAB-only CPU PLL driver + OPP tables + power_allocator thermal (decision 0016). Kernel
`7.4.0-rc6-a733bringup-r4+`, `logs/20261207-202842-cd55a3940952`: every OPP follows with the
expected voltage (A76 2002 MHz at 1.05 V: md5 of 256 MiB in 710 ms). Under the 120 s stress on all
8 cores the clusters throttle to about 1.4-1.5 GHz and stay at most 86 C. memtester passes.
Before the power_allocator, on `-r3`, memtester hit the 110 C critical trip
(`logs/20261207-185617-f2f48f2f166b`).

## Update 2026-12-08: mainline/BSP CPU ratio after the fix (DOD-CPU-01)

`lab/testes/cpu-ratio.sh`, governor `performance` on both kernels (both at 1794 / 2002 MHz),
`head -c 1G /dev/zero | taskset -c N md5sum`:

| core | BSP 5.15 (`logs/20261208-023928-seguro-cpu-ratio`) | mainline -r6 (`logs/20261208-024100-04667ef60d33`) | mainline/BSP time |
|---|---|---|---|
| cpu0 (A55) | 5.08 s | 4.86 s | 0.96 |
| cpu7 (A76) | 3.64 s | 2.78 s | 0.76 |

Mainline is no longer slower. The userspace differs (the BSP runs on the Radxa Debian 11 root, mainline
on trixie, with a newer coreutils `md5sum`), so part of the A76 gain is likely userspace, not the
kernel. 8 cores online on both.
