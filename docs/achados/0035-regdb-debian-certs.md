# 0035 — Our kernel rejected Debian's regulatory.db; Debian's certificate patch fixes it (#201)

Date: 2026-12-17. Found in the boot log of r13 and of the trixie-rc2 release kernel:

```
cfg80211: Loading compiled-in X.509 certificates for regulatory database
cfg80211: loaded regulatory.db is malformed or signature is missing/invalid
```

## Cause

Debian 13's `wireless-regdb` (2026.09.03-1~deb13u1) installs two databases and selects
`/lib/firmware/regulatory.db-debian` by `update-alternatives` (priority 100). That file is signed with
Debian's keys. Our kernel has `CONFIG_CFG80211_REQUIRE_SIGNED_REGDB=y` and
`CONFIG_CFG80211_USE_KERNEL_REGDB_KEYS=y`, which trust only the upstream keys
(`net/wireless/certs/sforshee.hex`, `wens.hex`). So cfg80211 refuses the database.

Effect: the AIC8800 is self-managed and is not affected, but every other Wi-Fi device (for example a
USB dongle) stays on the world domain: `iw reg reload` fails with -61 and `iw reg set <CC>` is ignored.

## Control on r13 (`regdb-ab-r13.txt`)

| database selected | `iw reg reload` | `iw reg set BR` → `iw reg get` global |
|---|---|---|
| Debian (default) | -61 (No data available) | `country 00` |
| upstream (`update-alternatives --set ... regulatory.db-upstream`) | ok | `country BR: DFS-FCC` |

(Switching back to the Debian file afterwards is not a clean second control: a failed reload keeps
the database already in memory.) The board was put back to the default (Debian, auto).

## Fix

Debian's own kernel carries "wireless: Add Debian wireless-regdb certificates" (Ben Hutchings,
`debian/patches/debian/`, `Forwarded: not-needed`): `net/wireless/certs/debian.hex` with the
certificates `benh@debian.org` and `romain.perier@gmail.com` (valid until 2120). We carry it
unchanged as `profiles/release/patches/0043`. The hex was checked against Debian's
`debian/certs/wireless-regdb-*.pem` (same SHA-256 of the DER bytes). No new code.

## Test on the board (r14 = main + 0043 + LAB 0044, software reboots only)

r14 was built with `PROFILE=release KREL_SUFFIX=-r14`, packaged with `aic8800-usb-modules` (which now
carries `patches-lab/aic8800/0003`, finding 0034) and installed by `lab/deploy-deb.sh` as
`trixie-pkg`; trixie-rc2 became `trixie-pkg-prev`. Order A-B-A: r14, rc2, r14.

| boot | `regulatory.db is malformed` | `iw reg reload` | `iw reg set BR` | trace_printk banner | `Unbalanced pm_runtime_enable` | Wi-Fi floor (RX/TX) |
|---|---|---|---|---|---|---|
| r14 #1 | 0 | ok | BR | 0 | 0 | 198 / 278 PASS |
| rc2 (control) | 1 | fails (195) | stays 00 | 1 | 1 | — |
| r14 #2 | 0 | ok | BR | 0 | 0 | 214 / 292 PASS |

Also on r14: `wifi-link` and `usb-vbus` PASS (4 disks, one SuperSpeed), and over SSH `eth` (938/938),
`ths`, `cpufreq` (120 s stress, max 87 °C), `cpu-ratio`, `bt`, `rtc`, `mac` and `memtester` (899M ×3)
all PASS (`r14-test-subset.txt`). No oops.

## Not tested

The watchdog test (it resets into the default extlinux entry, the vendor kernel) and the multi-boot
criteria on r14; a non-self-managed Wi-Fi device (none in the lab), so the user-visible effect is shown
with `iw reg` only.
