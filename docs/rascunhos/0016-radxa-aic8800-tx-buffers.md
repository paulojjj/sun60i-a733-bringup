# Draft 0016 — radxa-pkg/aic8800 pull request: transmit buffers that are not sent

Status: **draft, NOT sent**. The second agent's check is done (READY, 2026-12-26). Needs the human's review and authorization for this exact text.

## Existing work, checked on 2026-12-26
- radxa-pkg/aic8800 `main` (d0b8883, 5.0+git20260123.5f7be68d-12, the newest release): both defects present.
- Its 17 open pull requests (diffs read for these functions) and its closed ones (titles): none covers this. #130 (load and unload) and
  #131 (timed-out commands) are near; #131 frees rejected commands, not frames.
- The 15 public copies of `aicwf_usb.c` that GitHub code search returns, shenmintao/aic8800d80 (6398556) included: none has the fix.

## The project's rules
README: only how to build. No CONTRIBUTING, no template, no sign-off asked. Accepted pull requests (#115, #118, #128): branch from `main`,
one file per fix in `debian/patches/` plus its line in `series`, short text, a testing section. A bot asks for a linked issue; it is
optional (maintainer in #115).

## Form
Two commits, one per patch file of `0016-patches/`, each with its line at the end of `series`. Commit titles:
`usb: send the original buffer if the aligned copy fails` and `usb: free transmit buffers that are not sent`.

The files apply without fuzz after the series of d0b8883. Checked on a tree with its line endings normalised, as in
`scripts/build-aic8800.sh`: GNU patch here rejects some older patches of the series over CRLF (closed #120); their build converts the CRLF files with `dos2unix` in `.github/local/Makefile.local`. `aicwf_usb.c` itself has no CRLF.

## Title
usb: fix transmit buffers when a copy or a submit fails

## Text

Hi, thanks for maintaining this package. These are two small fixes for error paths in the USB driver (`aicwf_usb.c`), one patch each:

| Patch | Change |
|---|---|
| `fix-usb-tx-align-fallback` | In `aicwf_usb_bus_txdata()`, if the aligned copy can't be allocated, the URB gets an uninitialised pointer. It now gets the original buffer. |
| `fix-usb-tx-free-unsent` | When `usb_submit_urb()` fails, or a frame is still queued when the bus starts again, the aligned copy is not freed. Also, a frame with `cfm` set (EAPOL and some management frames) goes to `dev_kfree_skb()`, although it is the driver's own copy of the frame and not an sk_buff. Both places now free the buffer with the same helper as the normal completion. |

I found these by reading the code. I have not seen a crash from them.

**Tested** on a Radxa Cubie A7Z (AIC8800D80 on USB) with 5.0+git20260123.5f7be68d-12 on a mainline-based 7.4 arm64 kernel, `align_param=64` and `slub_debug=FZU`. A test build made some submits and allocations fail:

| Check | Result |
|---|---|
| 250 failed data submits, old cleanup | 250 aligned copies never freed |
| 249 failed data submits, new cleanup | all freed |
| 5 failed submits of `cfm` frames, new cleanup | no slab error, Wi-Fi reconnects |
| 4771 failed allocations of the aligned copy, with the fix | TCP keeps working, 100 MB with the right checksum |

With the default `align_param=8`, all TCP and UDP frames in a short trace were already aligned, so there the leak should be rare.

Not tested: the old cleanup with `cfm` frames, the restart path (suspend and resume), other chips, and the `CONFIG_ARCH_SUN60IW2P1` build, which has no aligned copy (I only compiled `aicwf_usb.c` with that option).

Not changed here: when a `cfm` frame is not sent, its original sk_buff still waits for a confirmation that never comes, and frames still queued when the driver is unloaded are not freed.

The patches also apply on top of #130 and #131.

I can split this into two pull requests if you prefer.

## Sources of the claims
Test: `docs/achados/dados-a7z-20261226/aic-r12-injection.txt`, `aic-r12-net.txt`, `aic-tx-injection.diff`. Alignment with the default:
`dados-a7z-20261225/usb-tx-trace-summary.txt`. The numbers count allocations of `aicwf_usb_bus_txdata()` in slab `alloc_traces`. The constant 1 in the
log is the `trace_printk()` banner of the driver, which contains "DEBUG" (their #106).
