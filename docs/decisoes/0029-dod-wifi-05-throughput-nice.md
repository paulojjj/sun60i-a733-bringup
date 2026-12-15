# 0029 — New DoD item DOD-WIFI-05 (Wi-Fi throughput, `nice`)

Date: 2026-12-15. Status: **accepted** (human, chat, 2026-12-15). Proposed by the product owner.
Context: finding 0031 (r13 equals the vendor kernel; TCP RX ~35 % of the PHY rate), #195.

## Decision

- Add **DOD-WIFI-05** as `nice`: a metric, not a release gate. DOD-WIFI-02 and the `wifi-link`
  floors (RX 50 / TX 100 Mbit/s, decision 0028 session) do not change.
- Method: same AP, channel and antenna position; A-B-A against the vendor kernel; N ≥ 5 runs of 20 s
  per direction; medians; interface packet counters next to iperf3 (finding 0031 showed iperf3 3.9
  hides UDP loss).
- Pass: (i) mainline median TCP RX ≥ 90 % of the vendor median (true on 2026-12-14, finding 0031),
  and (ii) median TCP RX ≥ 60 % of the PHY rate (`iw ... link` rx bitrate) in the same run.
- If the track (#195) reaches (ii), the product owner may propose promoting it to `should`.
- It does not block the trixie release.
