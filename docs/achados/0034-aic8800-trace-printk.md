# 0034 — The AIC8800 driver prints a DEBUG-kernel banner and wastes ~11 MB; radxa-pkg PR #106 fixes it (#199)

Date: 2026-12-17. Found while reviewing `dmesg --level=err,warn` on the trixie-rc2 release kernel
(`7.4.0-rc6-a733bringup+`): a few seconds after boot it prints

```
**   NOTICE NOTICE NOTICE NOTICE NOTICE NOTICE NOTICE   **
** trace_printk() being used. Allocating extra memory.  **
** This means that this is a DEBUG kernel and it is     **
** unsafe for production use.                           **
```

## Cause

Not our kernel: `aic8800_fdrv` (Radxa 6.4.3.0, `5.0+git20260123.5f7be68d`) calls `trace_printk()`
unconditionally in `rwnx_txdatacfm()` (`aic8800_fdrv/rwnx_tx.c:2394`, management-frame TX confirm).
The built module references `__trace_bprintk`; `aic_load_fw` and `aic_btusb` do not (`nm`). Loading
the module makes the kernel print the banner and allocate the per-CPU trace_printk buffers.

## Existing fix

radxa-pkg/aic8800 issue #105 and PR #106 (Pranav0-0Aggarwal, 2026-10-11, reported on a Cubie A7S): a
quilt patch that deletes the three lines and keeps the `trace_mgmt_cfm()` tracepoint. Open and
unreviewed on 2026-12-17; Radxa's `-12` release (2026-12-14) does not include it. The community fork
shenmintao/aic8800d80 still has the call. We did not write a new patch.

## A/B test (`0034-aic8800-trace-printk/boot-ab.txt`)

r13 kernel, entry `trixie-pkg-prev`, software reboots only, alternating the module file in
`/lib/modules/<krel>/updates/aic8800/`: A = the packaged module, B = the same prepared source plus the
PR #106 patch (built the same way). 90 s after SSH is up:

| boot | module | banner | `buffer_total_size_kb` | MemAvailable | Wi-Fi | oops |
|---|---|---|---|---|---|---|
| 1 | packaged | yes | 11280 | 7908156 kB | connected | 0 |
| 2 | PR #106 | no | 56 (not expanded) | 7921768 kB | connected | 0 |
| 3 | packaged | yes | 11280 | 7913044 kB | connected | 0 |
| 4 | PR #106 | no | 56 (not expanded) | 7922488 kB | connected | 0 |

With the patch the banner is gone, the trace buffers stay unexpanded and 9–14 MB more memory is
available after boot; Wi-Fi associates as before. The original module was restored afterwards (md5
checked).

## Action

- `patches-lab/aic8800/0003` carries PR #106 unchanged (author and Signed-off-by kept) in our
  `aic8800-usb-modules` package from the next kernel build; drop it when Radxa merges the PR.
- Draft 0008: a Tested-by comment for radxa-pkg/aic8800 PR #106 with these numbers. Not posted; the
  human reviews and authorizes it.

## Not tested

Throughput with the patch (the removed line only runs on management-frame confirms); a full battery
with a package built with 0003 (it runs on the next kernel build).
