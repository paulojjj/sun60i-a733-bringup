# 0031 — Wi-Fi on r13 equals the vendor kernel in the same session; floor for `wifi-link` (#193)

Date: 2026-12-14/15. Board: Cubie A7A, AIC8800D80 on the onboard USB hub (xHCI bus 1, 480M), antenna in
the DOC-02 position, same AP (`casa`, 5765 MHz, channel 153, 80 MHz), same address 10.1.91.100.
Kernels: r13 (`7.4.0-rc6-a733bringup-r13+`, trixie, `aic8800-usb-modules` 20261214192705+gaaaf793986c2)
and the vendor kernel (`5.15.147-10-a733`, Radxa root, extlinux entry `wifi`, Radxa DKMS module).
Both run driver 6.4.3.0 (same Radxa source, git 5f7be68) and the same firmware files (md5 equal,
`/lib/firmware/aic8800_fw/USB/aic8800D80` on both roots).

Method: the board is the iperf3 server, the VM the client (lab firewall, finding 0022); 20 s per run,
`placa RX` = VM to board. Order A-B-A: r13, vendor kernel, r13 again, all within ~2 h, no change to
the antenna or the AP. Data in `0031-wifi-r13-vs-bsp/` (`r13a-iperf.txt`: first r13 round, copied from the terminal).

## Result (Mbit/s)

| kernel | TCP RX (board receives) | TCP TX (board sends) | link at the end |
|---|---|---|---|
| r13 (A, power save on) | 111, 112, 161 | 217, 213, 213 | -55 dBm, rx HE-MCS 5 80 MHz |
| r13 (A, power save off/on/off, 2 runs each) | 110, 104, 122 | 204–217 | — |
| vendor 5.15 (B) | 139, 120, 97 | 214, 212, 216 | -55 dBm |
| r13 (A again, after reboot) | 79, 108 | 223, 222, 219 | -55 dBm, rx HE-MCS 6 80 MHz |
| r13 with `country_code=BR` (1 run, 10 s) | 151 | 225 | -57 dBm |

- **No regression on r13**: TCP RX and TX overlap the vendor kernel. RX is lower than the 267 of
  finding 0011 and the ~230 of finding 0022 on both kernels: radio conditions (the AP is now on
  channel 153 at HE-MCS 5–6; 0022 had 5745 MHz at HE-MCS 8; 0011 had -46 dBm).
- TCP RX is limited by loss on the air path: the VM sender sees retransmits in every 2 s interval
  (51 in 20 s, RX 71–153 per interval), with ~4 % of one core busy on the board (`aicwf_bustask` 8 %).
- Power save (`iw set power_save`), the `performance` governor and the xHCI IRQ on CPU2 changed
  nothing (UDP 250M, 2 runs each: 13–21 % loss in all settings). These agree with finding 0022.
- One empty run per series (no `receiver` line): the one-client iperf3 server was still closing the
  previous test (finding 0022). Not a Wi-Fi fault; `lab/wifi-iperf.sh` waits and retries once.

## The UDP difference was the tool (control)

UDP at 150/250 Mbit/s offered first read **0 % loss on the vendor kernel** against 6 % / 21 % on r13.
Before calling that a driver or USB problem, the control: count packets on the board's interface
(`/sys/class/net/wlan0/statistics/rx_packets`), which does not depend on the iperf3 version, and run
the vendor root's iperf3 (3.9, `chroot /mnt/p3`) as the server **on r13**:

| server on r13 | offered | iperf3 says | interface RX packets (sent ≈ 133900 / 223200, 1400 B) |
|---|---|---|---|
| trixie iperf3 3.18 | 150M | 141, 6.1 % loss | 125745 |
| trixie iperf3 3.18 | 250M | 208, 17 % loss | 185723 |
| vendor iperf3 3.9 | 150M | 140, **0 %** | 125267 |
| vendor iperf3 3.9 | 250M | 211, **0 %** | 189845 |

iperf3 3.9 reports 0 % while the interface received the same ~6 % fewer packets. The vendor-kernel
"0 %" was the old iperf3, not the kernel. Received UDP rate: r13 208–216, vendor kernel 217 — equal.
The packets that are lost are lost before the network stack on both kernels (no `UdpRcvbufErrors`,
no `rx_dropped` growth on r13), so they are lost on the air or inside the chip/driver, not in
mainline.

## Regulatory domain (for the user guide)

- Without `country_code` (`country-unset-r13.txt`): `phy#0 (self-managed) country 00`, 2380–2520 and
  5140–5980 MHz, every channel at 20 dBm, no DFS marks.
- With `options aic8800_fdrv country_code=BR` and a reboot (`country-br-r13.txt`): `country BR:
  DFS-FCC`, channels 52/100 marked radar detection, 27–30 dBm limits. This also confirms that the r13
  `aic8800-usb-modules` package carries `patches-lab/aic8800/0002` (`scripts/build-aic8800.sh`
  applies every `patches-lab/aic8800/*.patch`). The board was put back without the option.

## Floor for `wifi-link`

`lab/wifi-iperf.sh` runs on the VM after `wifi-link` (hooked in `lab/run.sh`): 10 s TCP per
direction, one retry, `METRIC wifi_iperf_rx/tx`, and `RESULT wifi_rx_floor` / `wifi_tx_floor`.

- Floors (accepted by the human 2026-12-15): **RX ≥ 50, TX ≥ 100 Mbit/s** (`WIFI_RX_FLOOR`, `WIFI_TX_FLOOR`). The lowest
  readings in this session were RX 79 and TX 204, on both kernels. The floors are well below those
  and well above what real breakage gives (USB at full speed 12 Mbit/s, a 2.4 GHz/20 MHz fallback,
  a stalled RX path), so radio noise does not fail the battery.
- The floors are not a speed goal. DOD-WIFI-02 still records the throughput against the baseline.
- Dry run on r13: RX 109 / TX 213, both PASS, the policy rule and the server cleaned up.

## Not tested

Other APs or channels, 2.4 GHz, more than ~2 h, the floor inside a full battery run (it runs on the
next battery), the vendor kernel with `country_code`.
