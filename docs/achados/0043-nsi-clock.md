# 0043: NSI interconnect at 100 MHz or 600 MHz: little gain for headless use

Issue #250. Measured on the Cubie A7A (A733 Rev A), 2026-12-31.

## Result

Our kernel leaves the A733 system interconnect (NSI) at 100 MHz; the vendor kernel runs it at 600 MHz. Raising it to 600 MHz changed almost nothing in what we use: the only repeatable difference was about 1.6 % more Ethernet transmit when sending and receiving at the same time.

**Decision (human, 2026-12-31): run it at 600 MHz anyway**, as the vendor does; it may help the GPU or NVMe later. Release patches 0048-0050 add the clock and set the rate in the Cubie A7A device tree only, because the A7Z was not tested at that time. The boot firmware of our Cubie A7Z already sets 600 MHz (see below); patch 0051 states it in that device tree too (human decision, 2026-12-31), for boot firmware that leaves 100 MHz.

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

## Cubie A7Z (2026-12-31)

**The boot firmware of our A7Z already sets the NSI to 600 MHz, so this board needs no change to get that rate.** Forcing 100 MHz lowers its Wi-Fi transmit by about 20 %.

- Firmware: a boot with the control device tree, which sets no rate, reads 600 MHz, even right after a boot that forced 100 MHz. The rate is therefore set again at each boot and is not left over from the previous kernel. This board has U-Boot 2026.04-6 (`g7358ae9f6c72`); our A7A, which starts at 100 MHz, has U-Boot 2018.07-9 (`g56bb8c6a2ea-dirty`). We did not look for the code that sets the rate.
- Voltage: `vdd-sys` (DCDC2) is at 800 mV on our kernel, at both rates. The vendor kernel on this same board reads 600 MHz and 800 mV (`a7z/v-vendor.txt`).

Same test kernel as on the A7A, seven software reboots into it. The control device tree is identical, once decompiled, to the one of our normal A7Z kernel. Wi-Fi: 5720 MHz, 80 MHz wide, signal -48 to -51 dBm in every boot.

| Measurement | 600 MHz (boots 1, 2, 3, 5, 7) | 100 MHz, forced (boots 4, 6) |
|---|---|---|
| **Wi-Fi TX (Mbit/s, two runs per boot)** | **221 to 238, mean 230.4** | **180 to 185, mean 182.5** |
| Wi-Fi TX with microSD read and memory copy at once (Mbit/s) | 221 to 234 | 178, 179 |
| Wi-Fi RX (Mbit/s, two runs per boot) | 268 to 290 | 249 to 286 |
| microSD, read (MiB/s) | 21.0 to 22.6 | 21.6 to 22.5 |
| Memory latency, one A76 (ns) | 179 to 182 | 181, 181 |
| Memory copy, 8 CPUs (MB/s, sum) | 8243 to 8524 | 8123, 8047 |

Boots 1, 3 and 7 set 600 MHz in the device tree; boots 2 and 5 are the control. Our normal kernel gave 232 and 239 Mbit/s of Wi-Fi TX afterwards (boot 8).

Software reboot, which uses the watchdog on this board (patch 0046), worked 5 of 5 times from 600 MHz and 2 of 2 from 100 MHz. No kernel message of level error or worse, no panic or oops, and the checksum of the 256 MB test file was right in every boot.

The cause of the slower transmit is not known. The Wi-Fi adapter of the A7Z is on the EHCI controller and the one of the A7A is behind the USB 3.0 controller, where the rate made no difference; that is a possible reason, not a proven one.

The memory benchmark uses 32 MiB buffers here (128 MiB on the A7A) because this board has 1 GB of RAM: do not compare the memory figures of the two boards. Scripts and raw output are in `0043-nsi-clock/a7z/`.

## Not tested

- GPU, NPU and video, which our headless system does not use. rabs reports 3.8 to 4.9 times in a GL test (https://forum.radxa.com/t/31851, post 5); we did not reproduce it.
- PCIe/NVMe (nothing connected) and faster USB disks: our drive is the limit at about 120 MiB/s.
- Stability over hours at 600 MHz, and power.

## Upstream

Nothing to send now. Chen-Yu Tsai wrote on 2026-12-18 (linux-sunxi) that the NSI is an interconnect provider, so a future patch may need that form and not only a clock.
