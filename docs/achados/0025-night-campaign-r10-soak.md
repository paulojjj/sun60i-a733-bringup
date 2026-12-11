# 0025 — r10 night campaign: USB-02, STAB-05, BOOT-05, RTC-01 and the 24 h soak

Date: 2026-12-10 to 2026-12-11. Kernel `7.4.0-rc6-a733bringup-r10+` (repo 6a329e3, the trixie-rc1
build), entry `trixie-pkg`, root on the test card. Human approved power-plug use for these tests
and the soak window (chat, 2026-12-10). Evidence: `docs/achados/dados-0025/` (serial logs gzipped).
USB layout since 2026-12-10: the unstable A-DATA SSD was removed; a USB 3.0 flash drive (vfat,
label ESD-USB) sits on the USB3 port at 5000M, a DataTraveler 2.0 joined the USB2 hub.

## USB-02: 1 h fio verify on a USB 3 disk (`usb02/`)
`lab/testes/fio-sd.sh` with `FIO_ERR_RE='sd [0-9:]+|usb [0-9]|xhci|uas'`, FIO_SIZE 1G,
FIO_RAND_SIZE 64M, on the USB 3.0 stick at 5000M: `fio_verify PASS 4 cycles`, `usb_errors PASS`.
Min: seq write 28, seq read 122 MiB/s (60 s rehearsal; the stick's 4k random write is ~0 MiB/s).

## STAB-05: 100 cycles, alternating plug power cycle and `systemctl reboot` (`stab05/`)
`lab/run-reboot.sh --profile trixie alternate 100`: `alternate_ok FAIL 97/100`,
`boot0_first_try PASS` (0 missing BOOT0, 0 retries), `other_failures 0`, `reboot_not_run 3`.
- The 3 misses are the harness: the `systemctl reboot` typed on the serial shell never ran
  (no "reboot: Restarting system"), and the runner recovered with a power cycle. The board did
  not fail to boot in any of the 100 cycles.
- `root_fs_clean` FAIL on 46 of the 50 power-cycle boots and on 0 of the 47 reboot boots: the
  ext4 journal replays after an unclean power cut (2 "recovery" lines each). No EXT4-fs error.
- `kernel` FAIL twice (r26, r42) with the right release printed: `EXPECT_KREL=` was lost on the
  serial line (same character-loss mode as the reboot misses), not a wrong kernel.

## BOOT-05: 20 hard power cuts while fio writes to the root (`boot05/`)
New `lab/run-powercut.sh` + `lab/testes/fio-cut.sh` (rehearsed; a corrupted 4 KiB block makes
`fio_closed_verify` FAIL). Cut after 16-59 s of writing (random):
`powercut_boots PASS 20/20`, `powercut_checks PASS 20/20`. Every cycle: login reached,
`ext4_no_errors PASS` (journal replay counted, 2 lines each), `fio_closed_verify PASS` on 3-14
files closed before the cut.

## RTC-01: 10 min powered off, no battery (`rtc01/`)
Board powered off by `systemctl poweroff` + plug off for 10 min, then booted `trixie-pkg`.
At login the clock read 2026-12-10T07:27:12Z while the VM read 07:39:33Z (12 min behind: the
time restored from the last saved clock, no RTC battery). systemd-timesyncd synchronised to
2.debian.pool.ntp.org within 2 min (`NTPSynchronized=yes`). The safe kernel could not read
`/dev/rtc0` (`RTC_RD_TIME ... Invalid argument`), consistent with no valid time in the HYM8563.
hwclock is not installed in the trixie image.

## Soak: 24 h mixed load (`soak/`)
`ENTRY=11 lab/run-sem-tx.sh soak-mixed 90000` (stress-ng 8 CPUs + 2 vm 50 %, fio verify on the
card and the USB stick, iperf3 --bidir on eth0 in 600 s chunks, iperf3 on Wi-Fi, temperatures):

| Result | Value |
|---|---|
| iperf_chunks | PASS 144/144, min tx 551 / rx 669 Mbit/s bidir |
| eth_error_counters, eth_link_drops, eth_dmesg_clean | PASS (carrier_changes 1 = initial) |
| no_oops_panic_lockup, stress_ng | PASS |
| fio_verify_sd / fio_verify_usb | PASS 1203 / 25 loops |
| wifi_load, wifi_link | PASS, 48 Mbit/s average over 24 h |
| temp_peak | **FAIL 90565 mC** (limit 83800, BSP peak under CPU load, finding 0010) |

- No critical-trip shutdown (the dmesg rule includes `critical temperature`).
- Under this load the big cores ran at 416 of 2002 MHz and the little cores at 1196 of 1794 MHz
  (sampled at 2h40). The power_allocator throttles, but the hottest zone still peaked at 90.6 °C.
  The BSP limit compares a CPU-only load with this mixed load, so the comparison is not
  like-for-like.
- Ethernet bidir is lower than on an idle board (~940): the eth0 RX/TX IRQs sit on CPU7/CPU6,
  the most throttled cores. Moving them to little cores is a possible follow-up.
- The VM-side Wi-Fi iperf JSON reported 0 for its 12 h runs (parser), so the Wi-Fi figure is
  the wlan0 byte counters.

## Read
- STAB-01, STAB-02: met by this run (the temperature limit belongs to STAB-04).
- STAB-04: no critical trip, but the peak is above the BSP figure: FAIL as written.
- BOOT-05 met; USB-02 met; RTC-01 met (no battery: behaviour recorded, NTP sets the time).
- STAB-05: the board booted in every cycle, including the 3 power-cycle recoveries; the criterion counts runner results: 97/100 (partial).
