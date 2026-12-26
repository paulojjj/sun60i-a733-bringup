# Draft 0016 — radxa-pkg/aic8800 pull request: transmit buffers that are not sent

Status: **draft, NOT sent**. Needs the human's review and authorization.

## Duplicate check, 2026-12-26
- radxa-pkg/aic8800 `main` (d0b8883, 5.0+git20260123.5f7be68d-12): both defects present; our patches 0004 and 0005 apply without fuzz.
- Its 16 open pull requests: none changes these functions. #130 (load and unload) and #131 (timed-out commands) are near.
- shenmintao/aic8800d80 `main` (6398556): same code, not fixed.

## Form
One pull request to `main`, two commits, each a file in `debian/patches/` plus a line in `series`, like #106, #110 and #130:
`fix-usb-tx-align-fallback.patch` (our 0004) and `fix-usb-tx-free-unsent.patch` (our 0005). The files are in `0016-patches/`,
made against `main` d0b8883 after its series, without fuzz. The USB driver compiles with them (7.4, arm64; line endings of the tree
normalised first, as in `scripts/build-aic8800.sh`). To do before sending: the human's review and Signed-off-by, repeat the check
above. The Debian package itself was not built, and the -12 version was not run on the board.

## Title
usb: fix the transmit buffers when a copy or a submit fails

## Text
Two small fixes in `aicwf_usb.c`, USB only:

| Patch | Change |
|---|---|
| `fix-usb-tx-align-fallback` | If the aligned copy can't be allocated, the URB was filled with an uninitialised pointer. It now sends the original buffer. |
| `fix-usb-tx-free-unsent` | A frame that is not sent (failed `usb_submit_urb()`, or left in the post list) now frees its aligned copy, and a `cfm` frame is freed with `kfree()`. It was passed to `dev_kfree_skb()`, but it is the driver's own `kmalloc()` copy (with `CONFIG_USB_NO_TRANS_DMA_MAP` it is the buffer's DMA memory, which is left alone). |

I found both by reading the code, not from a crash.

**Tested** on a Radxa Cubie A7Z (AIC8800D80 on USB), mainline-based 7.4 kernel, arm64, driver 5.0+git20260123.5f7be68d-11, with a
test build that makes some submits and allocations fail, and `slub_debug=FZU`:

| Check | Result |
|---|---|
| 273 failed data submits, before the fix (`align_param=64`) | 273 aligned copies never freed |
| 274 failed data submits, after the fix | none left |
| 5 failed submits of `cfm` frames, after the fix | no slab error, Wi-Fi reconnects |
| 4799 failed aligned copies, after the fix | TCP keeps working, 100 MB with the right checksum |

When a `cfm` frame is not sent, the original sk_buff still waits for a confirmation that never comes; these patches do not change that.

I did not run the old code with failed `cfm` submits. Not tested: other chips and `aicwf_usb_tx_prepare()`.
