# 0042 — Cubie A7Z: first boot of our kernel, Wi-Fi works

Date: 2026-12-25. Issue #232. PCB V1.10, 1 GiB LPDDR4, microSD.

- Kernel `7.4.0-a733bringup-a7z1+` (repo f3ba909, `PROFILE=release`), Debian 13 on p4
  (`lab/prep-a7z-trixie.sh`), booted from the vendor U-Boot menu; the Radxa entry stays the default.
- Data: `dados-a7z-20261225/` (`state.txt`, `iperf-*.txt`, `ping.txt`).

## Results
| Check | Result |
|---|---|
| Boot | login prompt 12 s after the menu choice; `systemctl is-system-running` = running, 0 failed units |
| CPUs, memory | 8 CPUs, 972 MiB |
| microSD, watchdog | root on p4, p3 and p8 mounted; `sunxi-wdt` active |
| Wi-Fi (AIC8800D80 on EHCI1, a69c:8d81) | associated at 5680 MHz, 80 MHz, -52 dBm; SSH works |
| iperf3, 15 s, 1 run | to the board 229 Mbit/s; from the board 90 Mbit/s |
| Bluetooth | `hci0` present; not used |
| PMIC | every declared voltage as in the device tree; unused rails off at 31.8 s, board still up after that |
| Temperature | 62-64 C about 1 min after boot |

The Wi-Fi needs USB 2.0 host v3 8/8 (Alastair D'Silva) and the PM0/PM1 enables (decision 0031).

## Notes
- The interface is `wlx<mac>`, not `wlan0` as on the vendor kernel. The copied NetworkManager profile
  was tied to `wlan0` and had to be fixed over the serial console; the install script now drops the name.
- SWOUT2 stays in use (microSD, pinctrl). This matters on V1.10, where it also feeds BLDOIN, which the
  upstream DTS (V1.11) does not describe.
- No cpufreq: no OPP table for the A7Z. The clock tree shows 1014 MHz for both clusters.

## Not tested
Soak, USB-C, HDMI, PCIe, Bluetooth traffic. No A/B run without
8/8 or without PM0/PM1, so this is not enough for a Tested-by. The low TCP TX rate is not explained (below).

## Wi-Fi send rate, same boot, 2026-12-25
A7Z to VM (VM is on another subnet, through the lab firewall), 8-12 s runs. The raw iperf3 output was not
kept; the values are transcribed in `tx-console-transcript.txt`:

| Traffic | Mbit/s |
|---|---|
| TCP to the board, 3 runs | 246, 247, 254 |
| TCP from the board, 3 runs | 92, 92, 92 |
| TCP from the board: 4 streams; reno; 1 MB window; pinned to cpu6 / cpu7; all cores kept busy | 93; 92; 92; 92 / 92; 92 |
| TCP from the board, ssh on port 22, 3 runs | 87, 87, 87 |
| UDP from the board, 300M / 400M offered | 245 / 244, loss at most 0.02 % in these two runs; 5 % and 17 % in two later ones (`tx-irq-thresh.txt`) |

- Not the radio rate, the CPU (cores 0-6 % busy), CPU idle, the congestion control or the window.
- The human confirmed that the firewall rule has no limit.

Control on the vendor kernel, same board, AP channel and firewall rule (`vendor-iperf.txt`): TCP to the
board 244, 236, 261; **TCP from the board 236, 237, 224**; UDP 264. With both CPU clusters limited to
1014 MHz (the clock our kernel runs at): 239, 236. ssh: 172, 199, 195.

So the cap comes from our kernel or its driver build, not from the network, the radio or the CPU clock.
Cause not found. The A7A sent 267-284 Mbit/s on 2026-12-23 with the same driver version, but there the
module is behind a hub on the DWC3; here it is on EHCI1.

## Reboot from our kernel: the board hangs
2026-12-25, 1 of 1 try, after 25 min of uptime. The log ends at `reboot: Restarting system`; no BOOT0, no
answer for about 2 min of listening, and the watchdog did not recover it. The human replugged the board and the
vendor system came up. Do not reboot from this kernel without a way to cut the power.

- The three software reboots from the vendor kernel or the layout initramfs the same day worked.
- Later the same day the smart plug was moved to the A7Z, so hangs could be recovered remotely.

| Kernel a7z1, reset method | Result |
|---|---|
| `systemctl reboot`, default command line | hang (1/1) |
| with `regulator_ignore_unused` | hang (2/2) |
| with `clk_ignore_unused pd_ignore_unused regulator_ignore_unused` | hang (1/1) |
| the same three, runtime PM forced on for the SoC devices | hang (1/1) |
| watchdog only (kernel panic, `panic=0`) | resets, BOOT0 after about 15 s (1/1) |

The first idea (cldo5 turned off as unused) was wrong. In every boot of our kernel whose console was
captured from U-Boot on, the vendor U-Boot prints:

    [SCP] ERROR: no /dram node: FDT_ERR_NOTFOUND
    [SCP] ERROR: refusing to start ARISC without trained DRAM parameters

and in every captured boot of the vendor kernel, whose DT has `/dram`, the SCP starts. So the likely cause
is PSCI SYSTEM_RESET waiting for an SCP that is not running. BL31 source was not checked. The A7A's
logs show an older BL31 (built 2025-02-26; A7Z: 2026-04-20) and an SCP that starts with our kernel
(`logs/20261208-023547-04667ef60d33/serial.log`, not in git).

Fix used here: profile patch 0046 (LAB-only) resets the A7Z through the watchdog before PSCI. Kernel
`7.4.0-a733bringup-a7z2+`: **14/14 software reboots** reached BOOT0 (10 consecutive ones in
`reboots-a7z2.txt`, BOOT0 4 s after the command; the other 4 are only in the raw serial logs, not in git). Not tested: power-off, which is also a PSCI call.

`lab/prep-a7z-trixie.sh` now drops `interface-name` from the Wi-Fi profile. That change was made after the
only installation and has not been run on a new one.

## TCP send rate, continued (a7z2)
Still 89.5-92.5 Mbit/s with: `tcp_pacing_shift` of the driver 5, 7, 8, 10; `ehci_hcd.log2_irq_thresh` 0 and 3
(`tx-irq-thresh.txt`). Then, on one boot and cumulatively, not one by one: Wi-Fi power save off, Bluetooth
stopped and unloaded, fq_codel, TCP ECN and timestamps off. EHCI raises about 8,070 interrupts/s with TCP and with UDP, so that is not the limit. usbmon captured
nothing on this kernel. Open.

## Chip revision and pad voltage (#230)
`lab/a733-rev.sh`, 2026-12-25, kernel a7z2 (with the 0xaaaaaaaa fix, `series.txt` item 13), about 3 min after
boot, one read. No log file was kept; the output is transcribed in `session-transcript-layout-rev.txt`:

| Register | A7Z | A7A (finding 0041, without the fix) |
|---|---|---|
| VER_REG 0x03000024 | 0x19038100 (bits [2:0] = 0: **Rev A**) | 0x19038100 |
| GPIO_POW_MOD_SEL 0x02000040 | 0x0aaaaaaa | 0x05555555 |
| GPIO_POW_VAL 0x02000048 | 0x01004400 | 0x01045440 |
| SGPIO_POW_MOD_SEL 0x07025340 | 0x000aaaaa | 0x00055555 |
| SGPIO_POW_VAL 0x07025348 | 0x00000005 | 0x00000005 |

So item 13 has the right value for this board. GPIO_POW_VAL differs from the A7A. On the A7Z the kernel had
already turned off the unused supplies of PC, PD, PE, PG, PJ and PK; see the second
read below.

Second read the same day, same kernel (a7z2), with `regulator_ignore_unused` on the command line, 47 s or more after boot (after
the 31.8 s point). Output copied from the session, no log file kept. Only GPIO_POW_VAL changed: **0x01044440**.
In sysfs `cldo5` (PC), `bldo1` (PE, PK) and `swout1` (PD, PJ) were enabled; `bldo5` (PG) was off: nothing had
turned it on.

| Banks | Supply | First read | Second read |
|---|---|---|---|
| PF, PH, VCC-IO | 3.3 V, on in both | 01 | 01 |
| PD, PJ | 3.3 V, off / on | 00 | 01 |
| PC, PE, PK | 1.8 V, off / on | 00 | 00 |
| PG | 1.8 V, off in both | 00 | 00 |

So the difference from the A7A in PD and PJ came from the disabled supply. PG remains unknown. The position of
PB reads 00 in both reads although its supply (VCC-IO) is on: it says nothing about PB.

## TCP send rate, third round (a7z2, 2026-12-25 evening)
`tx-driver.txt`, `tx-queue-sample.txt`. Control in the same session: 92.4, 92.4 Mbit/s.
- AIC8800 driver built without our three patches: 92.3, 91.8, 91.2. Our patches are not the cause.
- UDP from the board with full-size packets (1472 bytes): 232; with 700 bytes: 201. TCP with a smaller MSS:
  86-89. Not the packet size nor the packet rate.
- UDP both ways at once: the send side carries 147 and 212 Mbit/s with 103 and 60 coming in. Not the
  two-way traffic by itself.
- Driver threads as SCHED_OTHER; interrupt on cpu6 and threads on cpu7; all on cpu0; RPS to the big cores:
  92.1-92.3. Not the placement or priority. These were set one after the other on the same boot.
- During a run cwnd is 215, but only 74-96 segments are in flight, with more than 1 MB waiting in the
  socket; RTT goes from 1.7 to about 13 ms. The driver's own per-station queues are empty.

## TCP send rate: cause found, buffer alignment (2026-12-25)
A 0.4 s trace of the running board (`usb-tx-trace.sh`, results in `usb-tx-trace-summary.txt`; both with the
driver default `align_param=8`):

| | TCP | UDP |
|---|---|---|
| Transmit URBs in flight (median) | 79 | 69 |
| Completions per 125 us microframe | almost always 1 | 2 or 3 |
| DMA address modulo 64, all URBs | 8 | 16 |
| URB length | 1532 | 1508 |

So the USB queue was full and the controller sent only one TCP frame per microframe. The driver copies a frame
to an aligned buffer only if its address is not a multiple of `align_param`, a module parameter that can be
changed at run time. TCP from the board, one boot, in this order (`tx-align.txt`):

| `align_param` | 8 | 64 | 512 | 8 | 64 | 64 | 16 | 32 | 8 | 64 |
|---|---|---|---|---|---|---|---|---|---|---|
| Mbit/s | 92 | 231 | 233 | 92 | 229 | 232 | 228 | 233 | 92 | 231 |

With 64 the rate equals the vendor kernel's (224-239).

Interpretation, not proven: EHCI1 on this chip fetches buffers that start at 8 modulo 16 more slowly. Why the
vendor kernel does not show it was not checked (its buffers may be placed differently). The A7A has the module
behind the DWC3, not EHCI. Other EHCI devices could be affected as well: not tested.
