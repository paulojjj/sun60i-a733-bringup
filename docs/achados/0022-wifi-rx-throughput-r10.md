# 0022 — Wi-Fi throughput on r10: RX ~230 Mbit/s, no CPU or power-save limit (DOD-WIFI-02)

Date: 2026-12-09. Kernel: release r10 (`7.4.0-rc6-a733bringup-r10+`, trixie package, entry
`trixie-pkg`). Test: `lab/testes/wifi-perf.sh` via `ENTRY=11 IPERF_SECONDS=45 lab/run-seguro.sh
wifi-perf 1500`: one boot, one association (the image's NetworkManager profile), six rounds of 45 s
per direction, each changing one setting cumulatively, then the first setting again.
Log: `logs/20261209-153549-seguro-wifi-perf` (worktree of branch t/56-wifi02-rx); copies in
`docs/achados/dados-0022/` (test output and every iperf JSON).

## Result (Mbit/s; `placa_rx` = VM to board)

| round | setting | RX | TX |
|---|---|---|---|
| base | as booted: `ondemand`, NM power save, Bluetooth on | 232 | 250 |
| perf | + `performance` governor (A55 1794 MHz, A76 2002 MHz) | 231 | 251 |
| perf_ps0 | + `iw ... set power_save off` | 194 | 197 |
| perf_ps0_nobt | + `rfkill block bluetooth` | 195 | 243 |
| perf_ps0_nobt_irq7 | + xhci IRQ on CPU7 (A76) | 233 | — |
| base_again | back to the booted settings | 230 | — |

`—`: the VM's iperf3 client got `Connection reset by peer` on the control connection (the board's
one-client iperf3 server was still closing the previous test); `run-seguro.sh` now waits 2 s
between directions.

- Link: 5745 MHz, 80 MHz, HE-MCS 8 (432 Mbit/s) at -55 dBm, stable through all rounds.
- CPU: at most ~13 % busy on one core, soft-IRQ ≤ 7 %; the CPU is not the limit, and the
  `performance` governor gives the same numbers as the booted `ondemand`.
- Each setting was measured once, so there is no spread estimate. The round with power save off read
  16-21 % lower (194/197); that is a single-round observation, not shown to be caused by the
  setting. Bluetooth off and the IRQ on an A76 did not raise RX above the booted value.

## Reading against the earlier numbers

- r7 (2026-12-08, `logs/20261208-151230-seguro-wifi-bsp`): RX 161 / TX 276 over 1800 s per
  direction, AP on 5680/5700 MHz, signal -61 dBm at connect, TX MCS 7.
- Baseline (finding 0011, rc1, Radxa root, CPU fixed at 1014 MHz): RX 267 / TX 302, 30 s, -46 dBm.
- r10 here: RX ~230 (86 % of the baseline RX), TX ~250 (83 %), on another channel. The r7 → r10 rise
  and the gap to the baseline match the change in radio conditions (AP channel, signal); none of the
  tested settings raised the number, and the CPU is not the limit.

## Consequences

- DOD-WIFI-02 asks for the throughput to be recorded against the mainline baseline: recorded here.
  Its other part, the Wi-Fi share of the 24 h soak (STAB-01), is still to run.
- A clean comparison with the baseline would need the same AP channel and position; not pursued.
