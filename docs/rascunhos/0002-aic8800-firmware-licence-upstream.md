# Draft 0002 — AIC8800 firmware licence and mainline plan (Radxa / AIC)

Status: **posted** 2026-12-07 with the human's express authorization of the exact text: https://github.com/radxa-pkg/aic8800/issues/109#issuecomment-7484853125 (issue #61). Waiting for a reply.

**Existing threads (checked 2026-12-07), so we do NOT open a new issue:**
- `radxa-pkg/aic8800#109` (open, 2026-10-21, no reply): asks the redistribution terms of the
  AIC8800D80 **SDIO** firmware. Same question as ours, for SDIO. → we add a comment there (below).
- `#54`: Radxa confirmed with AIC that the driver source is GPL-2 (firmware not covered).
- `#25`: Radxa: files under `src/` are AIC's unmodified release, without a licence.
- `#30` (closed): "Does Aicsemi have any plans to upstream this driver?" Radxa: "Aicsemi did not
  respond to this question." → asking again adds nothing; we only offer to test.

Channel: comment on https://github.com/radxa-pkg/aic8800/issues/109 (public, from the human's
account). Before sending: re-read #109 for new replies.

---

Same need here for the **USB** variant (AIC8800D80 on the Radxa Cubie A7A, `src/USB/driver_fw/fw/aic8800D80/`,
tag `5.0+git20260123.5f7be68d-11`). We build the GPL-2 driver for a mainline kernel and ship it as a
prebuilt module package, but we cannot redistribute the firmware without explicit terms, so users
must fetch `aic8800-firmware` from Radxa.

An explicit binary-redistribution licence from AIC for the `fw/` files (SDIO and USB), in a form
acceptable to `linux-firmware`, would unblock distributions and is also a precondition for any
mainline driver (the linux-wireless AIC8800 SDIO RFC, July 2026, lists the same blocker:
https://lwn.net/Articles/1084468/).

If AIC or anyone starts a mainline driver for the USB variant, we can test it on the Cubie A7A.

Thanks,
<human's name>
