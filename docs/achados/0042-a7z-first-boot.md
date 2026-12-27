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
8/8 or without PM0/PM1, so this is not enough for a Tested-by. The low TCP TX rate is explained in
"cause found" below.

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
Cause found later, see "cause found" below. The A7A sent 267-284 Mbit/s on 2026-12-23 with the same driver version, but there the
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
nothing on this kernel. The cause was found later (below).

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

So frames were waiting in the USB queue (the driver has 200 URBs) and the controller sent only one TCP frame per microframe. The driver copies a frame
to an aligned buffer only if its address is not a multiple of `align_param`, a module parameter that can be
changed at run time. TCP from the board, one boot, in this order (`tx-align.txt`):

| `align_param` | 8 | 64 | 512 | 8 | 64 | 64 | 16 | 32 | 8 | 64 |
|---|---|---|---|---|---|---|---|---|---|---|
| Mbit/s | 92 | 231 | 233 | 92 | 229 | 232 | 228 | 233 | 92 | 231 |

With 64 the rate equals the vendor kernel's (224-239).

### Which addresses are slow
A diagnostic build of the driver copied every frame to a chosen offset from a 256-byte boundary
(`tx-offset-map.txt`; the change to the driver is not in git): at 0, 16, 32, 48 and 64 the TCP rate is 225-235 Mbit/s; at 1, 4, 8, 12, 20, 24, 40 and
56 it is 91-92. UDP behaves the same (245-246 against 93). So the start address must be a multiple of 16.

### Why the vendor kernel is fast
Traced in the same way (`usb-tx-trace-vendor.txt`): there every transmit buffer, TCP and UDP, started at a
multiple of 64, so the slow case did not occur. Whether it would be slow with other addresses was not tested.

### Cause in our kernel: the INCRX align bit
`sun4i_usb_phy_passby()` sets 0x701 in the PMU register of the port: bits 10 (INCR8), 9 (INCR4), 8 (INCRX align)
and 0. A diagnostic kernel (`tx-passby-diag.diff`) replaced that value; driver default `align_param=8`, so TCP
buffers at 8 modulo 16 (`tx-passby.txt`):

| Bits | INCR16 | INCR8 | INCRX align | TCP from the board, Mbit/s, one value per run |
|---|---|---|---|---|
| 0x701 (mainline) | no | yes | yes | 92, 92, 92, 92 |
| 0x8b01 (vendor source, with bit 15) | yes | no | yes | 92, 89 |
| 0xb01 | yes | no | yes | 92, 92 |
| **0x601** | no | yes | **no** | **231, 233** |
| **0xa01** | yes | no | **no** | **241** |
| 0x001 | no | no | no | 76 |

TCP to the board stays at 279-285 with 0x701, 0x601 and 0xa01. The value was changed between boots. Few runs
per value: one for 0xa01, two for 0x601. So, with bursts enabled, the 92 Mbit/s case needs both an address that is
not a multiple of 16 and bit 8 set. With bursts off (0x001) the send is slow for another reason: `align_param=64`
does not help there (75 Mbit/s). The vendor source (BSP
cubie-aiot-v1.4.8, `sunxi-hci.c`) also sets bit 8, and uses INCR16 instead of INCR8 on this chip.

What the manuals say (checked on 2026-12-26, after 0047 was merged): the A733 User Manual V1.00 does not describe this
register. The H6 V200 User Manual V1.1 (pp. 863-864) and the A64 User Manual V1.0 (p. 619) do. Bit 8 set: "start INCRx burst only on
burst x-align address"; clear: "Start burst on any double word boundary". And a note: **"This bit must enable if any bit of
11:9 is enabled."** Bits 9 and 10 are enabled here. So 0047 used a combination that those manuals forbid. The slow case is
consistent with the first sentence, but the manuals say nothing about speed or about what happens to an unaligned buffer. The
exact mechanism is not known: no bursts at all (0x001) is slower still, 76 against 92 Mbit/s. The transfers checked so far were
right (below), but that does not make it safe. `align_param=64` in the Wi-Fi driver gives the same rate and keeps the bit.

Two ways to fix it: `align_param=64` in the Wi-Fi driver, or not setting bit 8 for the A733 in `phy-sun4i-usb`,
which should cover any device on these ports. The second was profile patch 0047 (below), dropped because of that note.

### Fix in use: aligned buffers, kernel a7z4 (2026-12-26)
0047 is dropped. `/etc/modprobe.d/aic8800-a7z.conf` sets `align_param=64`, and driver patch `patches-lab/aic8800/0004` makes the
copy safe when memory is short. The kernel source is the same as a7z2 (tree dfec77e461fb). It was built from the working tree
before the commit, so `repo_sha` in its manifest (1fcc2e0) is the parent of the commit with these changes. Other USB devices on
EHCI1 with unaligned buffers may still be slow. Data: `dados-a7z-20261226/a7z4.txt`.

| 10 s runs | Mbit/s |
|---|---|
| TCP from the board, 3 boots, 9 runs | 233-240 |
| TCP to the board, 5 runs of 6 | 280, 281, 231, 282, 273 (one run failed to start) |
| UDP from the board, 300M offered, 2 runs of 3 | 246, 246, no loss (one run failed to start) |
| same boot, `align_param` 8, 64, 8, 64 set at run time | 92, 229, 90, 222 |

- Load, 300 s both ways at once: 63 Mbit/s from the board, 188 to it, 73 C, no kernel error.
- Integrity: 400 MB sent three times by the board, same SHA-256 every time. Then a smaller file, sent by the board and
  back, also the same; its size was not logged (meant to be 300 MB, cut short by a full tmpfs, 87 MB free at most).
- The failed runs are the iperf3 `Connection reset by peer` described below.
- `a7z2-align64.txt`: the same setting on a7z2, 226-238 Mbit/s from the board and 282-286 to it.
- Not tested: the install script with the new file. The A7A's
  Wi-Fi is behind the DWC3 and keeps the driver default of 8; it gets driver patches 0004 and 0005 with its next driver build.

### Wi-Fi driver: frames that are not sent (driver patch 0005, 2026-12-26)
Two places in `aicwf_usb.c` give a transmit buffer back without sending it: after a failed `usb_submit_urb()` and in
`aicwf_usb_tx_prepare()`. Both had two defects:
- the aligned copy was not freed (with `align_param=64`, one per TCP frame);
- `dev_kfree_skb()` was called also when the buffer holds the driver's own `kmalloc()` copy (`cfm` set), not an sk_buff.

Patch 0005 uses one helper for these two places and the normal completion. "Driver copies left" is the count of live allocations made in
`aicwf_usb_bus_txdata()` (slab `alloc_traces`): the aligned copies and the driver's copies of `cfm` frames. Test with injected failures (`aic-tx-injection.diff`,
`aic-tx-injection.txt`), a7z4 with `slub_debug=FZU`:

| Injection | Driver copies left | Kernel errors |
|---|---|---|
| old cleanup, 273 data submits failed | **273** | 0 |
| new cleanup, 274 more | **0 more** | 0 |
| new cleanup, 5 `cfm` submits failed, 3 reconnections | 0 more | 0, Wi-Fi back |
| 4799 aligned copies failed (patch 0004) | - | 0, TCP works, 100 MB with the right checksum |

The old cleanup was not run on `cfm` frames, as it can corrupt memory of a running system: that defect was found by reading
the code only. `aicwf_usb_tx_prepare()` was not exercised. Without injection, 2 boots (`aic-tx-0005-net.txt`): 220-230 Mbit/s from
the board (5 runs; a sixth failed to start), 266-284 to it. That was below the 233-240 measured without 0005, so both drivers were compared
side by side, one boot each in the order old, new, new, old, 4 runs per boot (`aic-tx-0005-ab.txt`, driver identified by
`srcversion`): old 215-233, new 227-236. So 0005 does not slow the send; the rate varies between runs and boots.

Known limit, older than the patch: when a `cfm` frame is not sent, its original sk_buff and `sw_txhdr` stay in the table that waits for the
firmware's confirmation (`usb_env.tx_host_id[]`), which never comes. Patch 0005 does not free those.

### Dropped: patch 0047, kernel a7z3 (2026-12-26)
`7.4.0-a733bringup-a7z3+` does not set bit 8 on the A733 (LAB-only). The driver only adds bits: one left set by the
bootloader would stay. The register read 0 before the write on the A7Z; not read on the A7A. A/B in one session, three boots, driver default
`align_param=8`, 10 s runs (files `dados-a7z-20261226/a7z3-*.txt`):

| Boot | Kernel | TCP from the board | TCP to the board | UDP from the board, 300M offered |
|---|---|---|---|---|
| 1 | a7z3 | 225, 224, one run failed | 255, 246 | 246 |
| 2 | a7z2 (control) | 91, 92, 91 | 258, 266 | 244 |
| 3 | a7z3 | 222, 226, 224 | 250, 251 | 246 |

- Receive was slightly lower on a7z3 (246-255 against 258-266, 4 and 2 runs). Too few runs to tell whether it is real; the
  earlier test by register value (0x701 against 0x601) showed no difference.
- Load: 300 s in both directions at once, 67 Mbit/s from the board and 170 to it; no kernel error, 71 C at the end.
- Integrity: 400 MB of random data read from the board three times over ssh, same SHA-256 every time.
- `Connection reset by peer` or `refused` at the start of some iperf3 runs. 60 runs of 1 s back to back, per boot: a7z3 0, a7z2
  0, a7z3 5 failures, and 5 again on that boot; with 1 s between runs, 0 of 60. No listen drops, TCP timeouts or
  checksum errors. This points to the iperf3 server reopening its port between runs, not to the USB path. Later the same
  error also appeared without 0047 (a7z2 and a7z4 with `align_param=64`), so 0047 is not its cause.

Not tested: other USB devices and the
A7A, whose EHCI port uses the same code. No existing fix was found in mainline, linux-next or the phy tree (next and fixes) on
2026-12-25, nor in the linux-sunxi and linux-phy archives (2026-12-26, draft 0015).

## Intermittent boot hang (not seen without `earlycon`; probable cause at the end)
Found during these tests: the board stops at about 1 s and stays silent until the power is cut.

| Kernel | Hangs / captured boots |
|---|---|
| a7z1 and a7z2 | 1 / 30 |
| diagnostic kernel (a7z2 plus the PMU value and one log line) | 5 / 16 |

The diagnostic kernel has the same release string as a7z2; only the build number differs (#3 against #2).

One hang followed a power cut, the others a software reboot. In all six the console stops in the middle of a
line, between the start of EHCI1 and the first messages of the main pin controller (2000000.pinctrl). (An earlier version took the garbage
after the last byte as a sign of the hang; ordinary power cuts leave the same bytes on the serial, so it is not.)
First hypothesis, replaced by the last section: a race between `earlycon` and the probe of the real UART driver, which takes over the
same port at about that time. The text on the wire may lag behind the kernel, so the hang can be later than the
last line suggests. Test: boot without `earlycon`. The watchdog does not help: nothing had started it yet.

### Campaign with and without `earlycon` (2026-12-25/26)
Same diagnostic kernel, 60 boots, alternating the two entries (`dados-a7z-20261226/hang-campaign.txt`):

| Command line | Hangs / boots |
|---|---|
| with `earlycon` | **7 / 30** |
| without | **0 / 30** |

Fisher's exact test, two-sided: p = 0.011. Six of the seven hangs followed a software reboot, so the power-cut problem of
issue #10 does not explain them. After all seven, no recovery message of the p4 file system appeared
on the next boot, so the kernel stopped before mounting it; it was not only the console.

In a good campaign boot with `earlycon` (`dados-a7z-20261226/uart-handover.txt`), EHCI1 registers its bus at 0.904 s and `ttyS0`
replaces the boot console between 1.065 and 1.103 s. In
five hangs the console text stops in that EHCI1 line, in two a few lines later (boots 22 and 44). This fits text
still being sent when the UART is taken over. A probable
cause was found later (last section), outside the UART driver. Not tested without the USB-serial adapter connected.

`earlycon` is now out of the A7Z's boot entry and of `lab/prep-a7z-trixie.sh`. Cost: no messages from the first
second if the kernel dies there. With 0 of 30, a rate of up to about 10 % is still possible, and
the campaign used the diagnostic kernel, not a7z3. The A7A entries still use it; no such hang is recorded there in this finding.

The campaign stopped once, after boot 22, when the VM lost the serial adapter (finding 0003), and once the menu was
missed and the vendor system booted. Neither is counted.

### Probable cause of the hang: the UART clock is switched off under `earlycon` (2026-12-26)
`earlycon` writes to the UART without holding its clock. `clk_disable_unused()` (late initcall) switches off every clock nobody has
enabled. If `8250_dw` has not probed yet, `bus-uart0` goes off while `earlycon` prints; `serial_putc()` in `8250_early.c` then polls
the line status without a time limit, with the console locked. `bus-uart0` has no flag that protects it in `ccu-sun60i-a733.c`.

Test on a7z4, `8250_dw` kept from probing (`initcall_blacklist=dw8250_platform_driver_init`), `earlycon keep_bootcon`, one boot each
(`earlycon-clock-test.txt`):

| Command line | Result |
|---|---|
| plus `clk_ignore_unused` | boots, SSH works, `earlycon` keeps printing; `bus-uart0` on with enable count 0 |
| without it | **hangs**: text stops in mid-line, silent for 71 s, no network; power cut needed |

This shows that switching off unused clocks hangs the board when `earlycon` prints and the UART driver never probes. That the
hangs of the campaign are the same case is an inference:
- For: `earlycon-clock-boots.txt` (made on the board by `earlycon-clock-boots.py`) has 61 boots with `earlycon` and both times. The clock
  switch-off came as little as 2.7 ms after the pin controller, which the UART needs, in three boots, at 0.923 to 0.934 s. In the 56
  boots without `earlycon` it was never under 60 ms. These boots did not hang; a hung boot leaves no journal. They show that the margin
  can almost vanish, not that it was crossed.
- For: the hangs stop at characters that should leave the UART at about 0.92-0.94 s. This is an estimate from the message times and 115200
  baud (full lines queued one after the other); it assumes that the hung boots had the timing of the recorded ones.
- Open: in the campaign `8250_dw` was not blocked. Its probe switches the clock on, which could end the wait of `serial_putc()`. Why the board did
  not recover is not shown. One possibility, not tested: the CPU stuck in `earlycon` is the one that should run that probe.

Another idea is not excluded for the campaign: `dw8250_setup_port()` writes all ones to offset 0xc0 and restores the old value right after,
without a lock against `earlycon`. On the A733 that offset is `UART_485_CTL` (A733 User Manual V1.00, 18.10.9.21, p. 1467). The test
above only shows that a hang does not need it.

Existing work: the class of problem is known. i.MX keeps the console clocks on itself (`imx_register_uart_clocks()`); a generic patch for
`stdout` clocks (André Draszik, v6, 2024) was not merged. Brian Masney's "clk: implement sync_state support" (v4, 2026-12-06, under review)
switches clocks off only after the consumers have probed, which should cover the tested case. So: test that series, no patch of our own.
Until then: no `earlycon`, or `earlycon clk_ignore_unused` when early messages are needed. The A7A entries use `earlycon` with the
same clock driver, so they are exposed too.
