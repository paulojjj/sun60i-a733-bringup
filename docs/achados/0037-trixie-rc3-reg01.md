# 0037 — REG-01 on tag `trixie-rc3`: pass, with software reboots only (#8, #206)

Date: 2026-12-17. Tag `trixie-rc3` = `main` 504060a (trixie-rc2 + findings 0034–0036: aic8800
trace_printk fix, Debian regdb certificates, combophy pm_runtime fix). CI release build (run
50011356968): kernel release `7.4.0-rc6-a733bringup+`, 140 patches, kernel tree f904a48b, config
bfd0fddd — the same tree and config as r14 (finding 0035).

## Result (third attempt, `battery-resultado.json`, `battery-results.txt`)

`lab/run-release.sh` from branch `t/206-soft-battery` (SOFT=1), starting on the running trixie:
**64 PASS, 0 FAIL, `pass: true`**. DoD rows: 4 pass, 9 partial (multi-boot criteria a single
battery cannot complete). Wi-Fi floor RX 201 / TX 264 Mbit/s; Ethernet 938/938; memtester 902M ×3;
watchdog reset after ~9 s (timeout 10 s).

**No plug use** (`serial-boot-events.txt`): two BOOT0 only — the software reboot into `trixie-pkg`
and the watchdog reset, after which `console.py exec --reset-entry 13` picked the test entry in the
menu (`reset during exec: picking entry 13`, `boot OK after reset`). The board ended on trixie-rc3.

## The two failed attempts before it

1. **dpkg on the FAT `/boot`** (`try1-dpkg-fat.txt`): installing trixie-rc3's
   `linux-image-7.4.0-rc6-a733bringup+` over trixie-rc2's package of the **same kernel release**
   failed: `unable to make backup link of './boot/vmlinuz-7.4.0-rc6-a733bringup+' before installing
   new version: Operation not permitted` (vfat has no hard links). Every CI release build has the
   same kernel release name, so **a user upgrading rc2 → rc3 hits this**. Workaround used: purge the
   old package first (`dpkg --purge aic8800-usb-modules-<krel> linux-image-<krel>`), then install.
   Lasting fix (proposed, issue to open): a unique kernel release per release tag.
2. **Wi-Fi modules built against a reconfigured tree** (`try2-bad-module.txt`): the
   `aic8800-usb-modules` package was built with `WORK` = the shared CI runner tree, and the CI build
   of PR #207 started reconfiguring that tree (without the release profile) 40 s before. The kernel
   has no `MODVERSIONS`, so the module loaded and misread kernel structs: `aicwf_parse_usb: Number of
   configurations: 166 not supported`, `probe failed -19`, no `wlan0` (3 boots of 3). Not a kernel or
   driver bug: rebuilt against a private tree with the identical config (checked by `config_sha256`
   and `kernel_tree`), the third attempt passed. `scripts/build-aic8800.sh` now refuses a tree whose
   config differs from the artifacts' (PR #207).

## Not tested

The multi-boot criteria on rc3 (r14, the same tree, had 30/30 software reboots on 2026-12-17 in an A/B with rc2, `logs/20261217-033800-reboot-reboot` on the lab machine); upgrade
from rc2 to rc3 with the workaround by a user following the guide.
