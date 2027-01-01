# 0043: NSI interconnect at 100 MHz or 600 MHz: little gain for headless use

Issue #250. Measured on the Cubie A7A (A733 Rev A), 2026-12-31.

## Result

Our kernel leaves the A733 system interconnect (NSI) at 100 MHz; the vendor kernel runs it at 600 MHz. Raising it to 600 MHz changed almost nothing in what we use: the only repeatable difference was about 1.6 % more Ethernet transmit when sending and receiving at the same time.

**Decision (human, 2026-12-31): run it at 600 MHz anyway**, as the vendor does; it may help the GPU or NVMe later. Release patches 0048-0050 add the clock and set the rate in the Cubie A7A device tree only, because the A7Z was not tested. The Cubie A7Z keeps the boot firmware's rate.

The tested kernel had the rate in the SoC dtsi instead of the board file; the decompiled A7A device trees are identical.

## Method

One test kernel, `7.4.0-a733bringup-nsi-fast+` (branch commit fb77aa0, `FAST=1`), with two device trees that differ only in the NSI rate. Four software reboots, alternating: 600, 100, 600, 100 MHz. The rate was read from `clk_summary` after each boot. CPU governor `performance`, CPUs at 1794 and 2002 MHz.

Scripts, benchmark source and raw output are in `0043-nsi-clock/`.

## Numbers

| Measurement | 600 MHz (boots 1, 3) | 100 MHz (boots 2, 4) |
|---|---|---|
| Memory latency, one A76 (ns) | 199, 199 | 199, 200 |
| Memory read, one A76 (MB/s) | 10254, 10269 | 10261, 10290 |
| Memory copy, 8 CPUs (MB/s, sum) | 6308, 6494 | 6456, 6411 |
| Ethernet TX, alone (Mbit/s) | 939, 938 | 937, 938 |
| Ethernet RX, alone (Mbit/s) | 939, 939 | 930, 939 |
| **Ethernet both ways, TX (8 runs)** | **923 to 929, mean 927** | **909 to 915, mean 913** |
| Ethernet both ways, RX (8 runs) | 926 to 931, mean 930 | 934 to 935, mean 934 |
| USB 3.0 flash drive, read (MiB/s) | 122, 121 | 123, 122 |
| microSD, read (MiB/s) | 22.1, 22.1 | 22.2, 22.1 |
| Wi-Fi RX (Mbit/s) | 190, 173 | 184, 177 |
| Wi-Fi TX (Mbit/s) | 239, 238 | 239, 241 |

With Ethernet both ways, USB, SD and a memory test at once, the USB, SD and memory figures also overlap between the two rates.

The both-ways runs are 4 under that combined load (two per boot) and 4 with Ethernet alone (boots 3 and 4).

Software reboot from 600 MHz worked 2 of 2 times. No panic or oops in the serial logs.

## Voltage

No supply change was found with this rate: the vendor NSI driver has no regulator code, and DCDC2 is at 800 mV on both kernels. That DCDC2 feeds the NSI is inferred from the rail name.

## Not tested

- GPU, NPU and video, which our headless system does not use. rabs reports 3.8 to 4.9 times in a GL test (https://forum.radxa.com/t/31851, post 5); we did not reproduce it.
- PCIe/NVMe (nothing connected) and faster USB disks: our drive is the limit at about 120 MiB/s.
- Stability over hours at 600 MHz, power and temperature, and the Cubie A7Z.

## Upstream

Nothing to send now. Chen-Yu Tsai wrote on 2026-12-18 (linux-sunxi) that the NSI is an interconnect provider, so a future patch may need that form and not only a clock.
