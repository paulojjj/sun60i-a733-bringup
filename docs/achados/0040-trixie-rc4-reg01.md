# 0040 — REG-01 on tag `trixie-rc4`: pass (v7.4 base)

Date: 2026-12-21. Tag `trixie-rc4` = `main` d63d1c9 (trixie-rc3 rebased on Linux v7.4 final,
finding 0039, decision 0030; issue #217).

## Build
CI release build of the tag (`workflow_dispatch` on `trixie-rc4`, profile `release`, run
50903906504): kernel release `7.4.0-a733bringup-trixie-rc4+`, 136 patches, `kernel_tree`
ffb835198bdaf9b5117b0cf36b4e88e98e27012d. That is the same source tree as the `-v74` test build of
finding 0039; only the kernel release name differs (`manifest.json`).

The CI `lab` job of that run failed without touching the board: on `workflow_dispatch` there are no
PR labels, so it takes the `lab/run.sh out boot` path, which deploys to the safe kernel
(10.1.50.113) while the board was on trixie (`ssh: connect to host 10.1.50.113 port 22: Host is
unreachable`, no `resultado.json`). As for rc3 (finding 0037), the battery was then run by hand.

## Result
`lab/run-release.sh <CI build>` (SOFT=1, `WORK` = the runner's kernel tree for the AIC8800
modules), starting on the running trixie: **64 PASS, 0 FAIL, `pass: true`**, 2083 s, no power
cycle. Same 64 result names as findings 0037 (rc3) and 0039 (v74).
Highlights: Ethernet iperf3 938/938 Mbit/s; Wi-Fi floor RX 138 / TX 236 Mbit/s (floors 50/100). The RX
value is below the 151-192 Mbit/s measured earlier the same day on v74 and rc3 (finding 0039); the
kernel source is the same as v74. Remeasured the same evening on rc4 with `lab/wifi-iperf.sh`, 5
runs of 10 s: RX 186, 190, 184, 197, 190 / TX 230, 234, 227, 229, 231 Mbit/s (same AP
b4:b2:e9:47:82:9c, 5765 MHz, signal -57 dBm, HE-MCS 7-8 80 MHz), i.e. the 138 was a one-off;
memtester 902M x3; watchdog reset at 9.0 s (timeout 10 s); 4 USB disks; BT scan 8 devices; THS
61-63 C idle; cpufreq stress 120 s, max 86 C.
Files: `0040-trixie-rc4-reg01/battery-results.txt`, `battery-resultado.json`, `manifest.json`.

## State
The board ends on trixie-rc4 (`trixie-pkg`), installed next to the earlier kernels thanks to the
per-tag kernel release name (#209).

## Open point
`build-lab.yml` runs `lab/run.sh` (old deploy flow) on a tag dispatch instead of
`lab/run-release.sh`, so the tag's CI `lab` job cannot pass from a board running trixie. Candidate
fix: use `run-release.sh` when `github.ref` is a tag. Not changed here.
