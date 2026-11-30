# Finding 0007 — Ethernet on mainline (base B): missing PHY and slow TX

Date: 2026-11-29. Kernel: 7.4.0-rc1, base B (`sunxi/for-next` @ `abcb290978fb` + series from `series.txt`
+ `patches/0001–0006`). Board: the lab's Cubie A7A, test card, entry "2: teste".
Files cited: `0007-eth-mainline/`.

## Summary

- The first mainline boot panicked because of `root=UUID=` without an initramfs. Fixed with `root=PARTUUID=` in the "teste"
  entry (`lab/prep-placa.sh`).
- **Missing PHY** (`MDIO device at address 1 is missing`): fixed with the ID-based compatible
  `ethernet-phy-id7b74.4412`, as in the BSP DT (finding 0004). Without the ID, phylib reads the ID during the bus
  scan before releasing the PHY reset (PH16), which is only released when the device is registered.
- **Slow TX**: with `tx-internal-delay-ps = <1620>` TX came out at 106 Mbit/s, with 1066 retransmissions in 5 s
  `[04]`. With 2160 ps, the BSP value (`tx-delay = 12` × 180 ps), TX goes to 931–938 Mbit/s with 0
  retransmissions `[05]` `[10]`.
- Final result `[10-final-*]`: boot with 0 errors in dmesg, link 1000/Full, DHCP, ping 0 % loss, **TX 938 Mbit/s**,
  **RX 843 Mbit/s**, 0 interface errors. eldo1 read on mainline gives **1075 mV** (decision 0004) `[10-final-teste-diag]`.

## Discarded hypothesis: the PHY's 25 MHz clock

On the BSP `gmac0-phy` is enabled at 25 MHz (`aw,soc-phy-clk-en`), and mainline does not enable it. I tested a patch to
`dwmac-sun55i` that requested an optional `phy` clock:

- with the clock and the c22 compatible, the PHY stayed missing `[02]`;
- with the clock and the ID-based compatible, the PHY worked `[03]`;
- **control without the clock** and with the ID-based compatible: `gmac0-phy` off and the PHY works the same, with TX 932 Mbit/s `[06]`.

Conclusion: on this board the PHY does not depend on the SoC clock. The patch was discarded. It is kept in the branch
`keep/phy-clock-experiment` of the worktree `../wt/work-b/linux`.

## Pending items

- ~~RX between 843 and 872 Mbit/s~~ — **resolved without changing anything in the kernel** (see the section below).
- `checkpatch` flags `ethernet-phy-id7b74.4412` as undocumented. It is a known false positive: the pattern is in
  `ethernet-phy.yaml`. **Confirmed:** `make CHECK_DTBS=y` on the A7A DTB gives no warning `[13-dtbs-check]`.
- Lab bug fixed along the way: `eth.sh` read `bits_per_second` with `-F': '`, but iperf3 3.9 uses a TAB, and so it
  always gave 0. The "iperf 0" numbers in earlier logs should be ignored.

## RX: new measurement (2026-11-29 ~22:15) — 938 Mbit/s

Same build as the final round (`out/`, `repo_sha` 2539403, 7.4.0-rc1, patches 0001–0006). Nothing changed in the DT or the driver.

- `lab/run.sh out rxperf` (new `lab/testes/rxperf.sh`, 10 s iperf3 `-R`, per-core CPU read from `/proc/stat`)
  `[11-rxperf-*]`:
  - **baseline: 938 Mbit/s**, about 22.5k IRQ/s. cpu0 is 96 % busy (51 % in softirq) because it handles
    the IRQ and also runs iperf3; even so, it reaches 938;
  - `-P 2`, RPS set to `ff`, IRQ pinned to cpu4 or cpu7, iperf3 at `-A 7`, `rx-usecs` 64 or 300: **all give 937–938**;
  - the default coalescing is `rx-usecs 205`, with ring 512/1024. `rx-usecs 0` is not accepted;
  - **there is no cpufreq on mainline**: `/sys/devices/system/cpu/cpufreq/` does not exist, so the CPU stays at the frequency
    left by boot. This does not limit 1 Gbit/s.
- `lab/run.sh out eth eth` (two 30 s rounds on the same boot, the first right after boot) `[12-eth2x-*]`:
  **TX 938 / RX 938** in both, with 0 errors. The metrics of the two rounds are in `12-eth2x-serial-metricas.txt`.
  At the time, `run.sh` overwrote `teste-eth.txt`; this has been fixed.

**Conclusion:** mainline RX equals the BSP's (939) and passes the 900 target. The 843/872 from the previous round
did not repeat in three measurements. Probable cause, **not confirmed**: load on the VM, which is also the iperf3 server
(kernel builds were running at the same time). If the number drops again, run `rxperf` right then and look at the VM load.

Separate pending item, with no effect on the network: cpufreq (DVFS) support for the A733 is missing on mainline. It is left for
research (upstream series?), not for PR #17.

## Fixes after the manager's review (PR #17, 2026-11-29)

- `kernel_head` of the manifests and results in this folder: the value `6e4ec452c` had been written by hand.
  The tested kernel is **`50c7f6258`** (patches 0001–0006 on top of base B), kept in the branch
  `keep/tested-50c7f6258` of `../wt/work-b/linux`.
- The message of patch 0005 was rewritten (RX 938, strap source: schematic v1.10 p18, R175/R176,
  and why `rgmii-id` and not the BSP's `rgmii`). Only the message changed: the tree of the new HEAD
  (`6330b60ee`) is identical to that of `50c7f6258` (`git diff 50c7f6258 6330b60ee` empty), so the measurements
  remain valid. The strap is still read only from the schematic, not checked on the board.
- `lab/testes/rxperf.sh` now restores the original `rx-usecs` at the end (before, it stayed at 300).
