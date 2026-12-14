# 0026 — BSP kernel under the same mixed soak: hotter than r10, and it hung after ~80 min

Date: 2026-12-11. Kernel: BSP `5.15.147-10-a733` (safe entry 1, Radxa bullseye root on p3).
Purpose: DOD-STAB-04 compares the r10 peak with "the BSP peak under CPU load" (83.8 °C, finding
0010), but the 24 h soak on r10 is a mixed load (finding 0025). The human chose to measure the BSP
under the same load for 2 h (chat, 2026-12-11). Evidence: `docs/achados/dados-0026/`.

## Setup
- Same `lab/testes/soak-mixed.sh` and `soak-mixed.conf` as the r10 soak, `SOAK_SECONDS=7200`,
  through `ENTRY=1 lab/run-sem-tx.sh soak-mixed 9000` (`20261211-bsp-soak.sh`).
- Deviations from the r10 run:
  - no Wi-Fi traffic: the BSP root does not bring up wlan0 by itself (less load on the BSP);
  - bullseye can no longer install `fio` (archived dependencies, 404), so `fio` ran from the
    trixie root (p4) in a chroot (`/usr/local/bin/fio` wrapper); the card writes land on p4
    and the USB writes on the same USB 3.0 stick.
- Temperatures: every thermal zone each 60 s (TEMP lines in `teste-soak-mixed.txt`).

## Result
| | BSP 5.15, same load | r10, first 2 h of the 24 h soak (finding 0025) |
|---|---|---|
| Peak (hottest zone) | 91.3 °C (81 samples, ~81 min) | 90.6 °C (120 samples) |
| Mean of the per-sample maximum | 89.0 °C | 87.9 °C |
| eth0 bidir per 600 s chunk (tx / rx Mbit/s) | 642/201 at start, ~530/100, then 0/87 at chunk 9 | 551-698 / 669-810 |

- At ~81 min (chunk 9) the BSP stopped sending on eth0 (tx=0) and the runner's ssh session
  ended with `Timeout, server 10.1.50.113 not responding`. The board answered ping, but not ssh
  or the serial console, and it was recovered with a power cycle. No oops or panic line reached
  the serial log (the runner holds TX in break; the BSP console is ttyAS0).
- The r10 kernel ran the same load for 24 h with no failure (finding 0025).

## Read
Under the mixed load the BSP peak is above 83.8 °C as well, and above the r10 peak. The 83.8 °C
figure was a CPU-only load, so it is not a like-for-like limit for STAB-04. Decision 0022
re-states the criterion.
