# Draft 0006: [PATCH] arm64: dts: allwinner: sun60i-a733: Add watchdog node

Status: **SENT** 2026-12-14 after the human reviewed the exact e-mail and expressly authorized it (rule 4): `<20261214221138.17409-1-paulojjj@gmail.com>`, https://lore.kernel.org/r/20261214221138.17409-1-paulojjj@gmail.com. Original note: the human had to review the exact e-mail
(`0006/0001-arm64-dts-allwinner-sun60i-a733-Add-watchdog-node.patch`) and an express
authorization for it (CLAUDE.md rule 4). Issue #186. Human decision to post it: chat, 2026-12-14.

## Duplicate search (global rule), 2026-12-14
- lore (b4 search API): no Linux posting of an A733 watchdog DT node. Searches: `"sun60i-a733-wdt"`,
  `s:a733 AND (s:watchdog OR s:wdt)`, `s:sun60i AND s:wdt`, author `f:tien.nguyenminh`.
- The binding is Nguyen Minh Tien's, applied by Guenter Roeck on 2026-12-08 (watchdog tree).
- Alastair D'Silva's U-Boot A733 series (2026-11-13, 25/26) has the same node in its dtsi
  (same reg, IRQ 106, clocks): Cc'd, mentioned below the `---`.
- Maintainer tree: `sunxi/dt-for-7.5` @ 2f8e02bf2 and `sunxi/for-next` @ c9700803 (git ls-remote,
  2026-12-14) have no watchdog node in `sun60i-a733.dtsi`.

## Checks
- Based on `sunxi/dt-for-7.5` 2f8e02bf2 (`base-commit` in the patch); applies cleanly.
- `checkpatch.pl --strict`: only the known `Assisted-by` false positive (BAD_SIGN_OFF, decision 0009)
  and "compatible appears un-documented" (the binding is in the watchdog tree, not in sunxi yet).
- `make CHECK_DTBS=y allwinner/sun60i-a733-cubie-a7a.dtb` on dt-for-7.5 with the binding applied
  locally: no warning for the node (the two remaining warnings, pinctrl interrupts and
  `x-powers,axp318w`, are from series in other trees).
- Changes from our profile 0022 (tested): `reg` written as `0x02050000` (file style, same value) and
  a reworded commit message; author/committer = the human.

## Test evidence (r13, 2026-12-14)
`lab/testes/watchdog.sh` on `7.4.0-rc6-a733bringup-r13+` (`0006/wdt-r13-serial.log.gz`):
probe `sunxi-wdt` (max timeout 16 s), systemd RuntimeWatchdog 15 s active; armed at 10 s and fed for
20 s: no reset (control); pings stopped: last serial mark 9.0 s, then BOOT0 (reset at 9.0-9.5 s).
Board came back on r13 by itself. Earlier: finding 0009 (2026-11-30), 2 runs, same result.

## Sending
`git send-email --suppress-cc=all` of the patch file as is (To/Cc are in its header).
