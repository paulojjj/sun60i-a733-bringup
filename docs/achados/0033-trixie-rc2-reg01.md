# 0033 — REG-01 on tag `trixie-rc2`: pass after two environment fixes (#8)

Date: 2026-12-15/16. Tag `trixie-rc2` = `main` 7486b9c, built by CI with `profile: release`
(run 49678514587; `manifest.json`: kernel release `7.4.0-rc6-a733bringup+`, 138 patches, kernel tree
6868a6f5). Installed on the trixie root as `.deb` by `lab/run-release.sh` (entry `trixie-pkg`).

**This build is not byte-identical to r13** (hand-assembled, 140 patches, tree 81587024). The release
ships the repo-built kernel, so this battery, not the r13 runs, is the release evidence.

## Battery (`lab/run-release.sh`, 2026-12-15 21:32–22:00 BRT)

`battery-resultado.json`: 52 PASS, 9 FAIL. Every FAIL is in two tests:

| test | failures | cause | control |
|---|---|---|---|
| `wifi-link` (×2), `wifi-bsp` | not associated, no 5 GHz, no IPv4; `conexao` | the home AP moved to channel 144 (5720 MHz, 80 MHz on 132–144). NetworkManager 1.52.1 (trixie) has no channel 144 in its 5 GHz table (`nmcli dev wifi list` shows `CHAN 0`), so a profile with `802-11-wireless.band a` never matches the AP: `reason 'ssid-not-found'` | r13 (`trixie-pkg-prev`) fails the same way with the AP on 144 (2026-12-15 22:01) |
| `usb-vbus` | 3 disks (want 4), no SuperSpeed link | the USB 3 disk and one stick were out of the ports since the 2026-12-14 changes | r13 `lsusb -t` on 2026-12-14 showed the same 3 sticks and an empty 10000M bus |

All other tests pass (boot, link, eth, THS, cpufreq, cpu-ratio, BT, RTC, MAC, memtester, watchdog).
`partial` rows in `resultado.json` are the multi-boot criteria, which one battery cannot complete
(same as earlier batteries).

## The NetworkManager bug is already fixed upstream

NetworkManager commit 499427a8 "wifi: update the list of 5GHz channels" (Beniamino Galvani,
2026-01-15) adds channel 144; it is in 1.58.0 and later. Debian has 1.58.1-1 outside trixie; trixie
stays on 1.52.1. Nothing to send upstream. Workaround on trixie: do not lock the profile to a band;
to stay on 5 GHz when the SSID also exists on 2.4 GHz, lock it to the AP's 5 GHz BSSID instead
(user guide §5).

## Retest on the same build after the fixes (2026-12-16)

Physical: USB 3 disk back in the USB 3 port, one stick per USB-A port (human). Wi-Fi profile on the
board: `band` unset, `bssid` = the AP's 5 GHz BSSID (not in the repo). Board moved by software
reboots only (r13 → `trixie-pkg`).

- `teste-wifi-link.txt`: associated, 5720 MHz, IPv4; `lab/wifi-iperf.sh` RX 142 / TX 272 Mbit/s,
  both floors PASS.
- `teste-usb-vbus.txt`: 4 disks, `usb3_link` PASS (127 MB/s at 5000M), the three USB 2 sticks read
  11–38 MB/s.

Not covered by the retest: the tests ran over SSH after boot, not by the serial per-boot hook; one
boot.
