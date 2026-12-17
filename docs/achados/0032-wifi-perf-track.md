# 0032 — Wi-Fi performance track: the link carries ~300 Mbit/s; single-stream TCP is the limit (#195)

Date: 2026-12-15/17. Board: Cubie A7A, AIC8800D80 (`a69c:8d81`) on the onboard USB 2.0 hub, kernel r13
(`7.4.0-rc6-a733bringup-r13+`), driver Radxa 6.4.3.0 (`5.0+git20260123.5f7be68d`). Method as in
finding 0031: board = iperf3 server, VM = client, 20 s runs, interface packet counters for UDP.
Product-owner plan and caps in #195; DOD-WIFI-05 (decision 0029). Data in `0032-wifi-perf-track/`.

The home AP moved from channel 153 to channel 144 (5720 MHz, 80 MHz) between 2026-12-15 and 2026-12-16
(finding 0033); the AP is not under our control. Numbers from the two channels are not compared.

## Desk research (step d)

- Radxa `aic8800` release `-12` (2026-12-14): firmware path and USB ID changes only, nothing on
  throughput.
- The driver Makefile has `CONFIG_USB_RX_AGGR = n` ("D80 support both"), but `aicwf_usb.c` switches RX
  aggregation on at probe for PID `0x8d81` (`USB_PRODUCT_ID_AIC8800D81` → `aicwf_usb_rx_aggr = true`).
  It is already on for this board.
- Community driver `shenmintao/aic8800d80` PR #147 ("optimize throughput, latency, RX/TX pipeline",
  closed unmerged on 2026-11-24 because it mixed six changes): reorder timeout 50 → 6 ms, `ps_on` off,
  RX URBs 20 → 64, no `FILTER_TCP_ACK`, thread affinity/priority. We tested its changes one at a time.
- No published iperf numbers for the AIC8800D80 over USB were found.

## A/B results (one change at a time, interleaved A-B-A-B, TCP RX = VM to board, Mbit/s)

| change | how | control (median, N=6) | change (median, N=6) | verdict |
|---|---|---|---|---|
| `reorder_timeout` 50 → 6 ms | sysfs at runtime (0660), channel 153 | 116 | 120 | noise (weak: noisy block, one PHY dip to 115) |
| `AICWF_USB_RX_URBS` 20 → 64 | rebuilt module, `rmmod`/`insmod`, channel 144 | 181 | 182 | noise; UDP 150M lossless on both |
| `CONFIG_FILTER_TCP_ACK` y → n | rebuilt module, channel 144 | 175 | 157 | **worse** (-10 %): keep the filter |

Both rebuilt modules come from the same prepared source tree as a control module built the same way;
the only source difference is the one line (`aicwf_usb.h` or the Makefile). Power save, governor and
IRQ placement were already ruled out (findings 0022, 0031).

## Where the ceiling is (channel 144, stock driver, `ceiling-r13.txt`)

| test | result |
|---|---|
| UDP 300 Mbit/s offered, interface counters | **291–299 Mbit/s received** (0.2–2.8 % loss) |
| TCP, 1 stream (×3) | 162, 168, 162 |
| TCP, 4 streams (×3) | 202, 214, 216 |
| link | rx 360 Mbit/s (HE-MCS 7, 80 MHz), tx 480 Mbit/s, -56 dBm |

- The radio, the USB 2.0 path and the driver deliver ~300 Mbit/s to the stack, which is ~83 % of the PHY
  rate. The USB path is not the bottleneck.
- One TCP stream reaches ~46–50 % of the PHY rate and four reach ~58 %. The sender sees retransmits in
  every run (tens to hundreds per 20 s). Interpretation (not measured directly): TCP backs off on the 1–3 % air loss and shares airtime with
  its own ACKs. This is the usual single-stream TCP behaviour over Wi-Fi, not a driver defect we can
  point at.

## Conclusion

Within the caps, no driver change beats the noise; one makes it worse. DOD-WIFI-05 (ii) (single-stream
TCP RX ≥ 60 % of PHY) stays unmet: 165/360 ≈ 46 %. What would move it is the radio side (less loss: AP
channel, antenna placement), which the human cannot change on the AP. Nothing to report to Radxa or AIC:
the closest community proposal (PR #147) is either neutral or harmful on this board when tested one
change at a time. That result is useful to others and can go in the Radxa forum status post.

## Addendum 2026-12-17: Bluetooth coexistence and the country code

- **Bluetooth** (`bt-coex-ab-r13.txt`): radio soft-blocked through `/sys/class/rfkill/rfkill1/soft`
  vs unblocked, interleaved, N=6 per side: TCP RX median 198.5 vs 198.5 Mbit/s, TX 277-294 on both.
  No effect. (A first attempt used the `rfkill` command, which the image does not have; that run was
  discarded.)
- **Country code** (`country-ab-r14.txt`, `country-br-r14-observations.txt`; r14, boots
  00/BR/00/BR, software reboots): with `country_code=BR` the transmit power stays at 18 dBm (the
  driver is built with `CONFIG_POWER_LIMIT = n`), so the country cannot raise throughput. With BR the
  board was not associated during the runs in either BR boot; in boot 4 it was still not connected at
  uptime 984 s and its scan listed only the AP's 2.4 GHz BSSs, none on 5720 MHz (channel 144). In boot
  2 NetworkManager joined only ~385 s after boot, after the runs. With no country it connects at once
  (RX 200-230, TX 295-298). Control on trixie-rc2 with BR (one boot, last lines of
  `country-ab-r14.txt`; fields: kernel, param, uptime, Connected 0/1, ...): not connected at 167 s and
  0 BSS on 5720 vs 6 on 2462, so it is not caused by the r14 changes. Not proven which part drops
  channel 144: the driver's BR table splits 5470-5725 / 5725-5850 and channel 144 (5710-5730) sits on
  that edge, and the driver source maps BR to the firmware region FCC (`rwnx_platform.c:249`, a source
  reading, not a measurement).

## Not tested

Moving the two idle USB sticks off the hub; another AP or a phone at the same spot; 2.4 GHz; TX-side
tuning; congestion control on the sending side (internet servers choose their own).
