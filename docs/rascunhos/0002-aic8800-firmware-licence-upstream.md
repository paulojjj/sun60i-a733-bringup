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

---

## Follow-up plan (agreed with the human on 2026-12-10)

State on 2026-12-10: #109 open, our comment is the only one, no reply from Radxa or AIC. A daily
read-only check runs as a scheduled task and notifies the human of any reply.

Practice followed: wait 1–2 weeks before a reminder; one channel at a time, escalating only when
the previous one stays silent; #109 stays the single place of record and the other channels link
to it; mention only the person who already handled the topic (`RadxaYuntian`, who checked the
driver licence with AIC in #54); ask for something small and concrete and accept a "no".
Only AIC (the copyright holder) can grant the licence; Radxa can only forward the request.
Nothing is blocked meanwhile: users install `aic8800-firmware` from Radxa's repository.

| When | Step | Who posts |
|---|---|---|
| until 2026-12-21 | daily check only | — |
| 2026-12-21 | text A: reminder on #109 — **posted** | agent, with the human's express authorization |
| ~2027-01-10, if no reply | text B: new topic on the Radxa forum, Cubie A7A category | the human |
| later, optional | text C: e-mail to Radxa support (address from radxa.com/about, to be confirmed by the human) | the human |

Before each step: re-read #109; if there is a reply, stop and report instead.

### Text A — reminder on #109

**Posted** 2026-12-21 with the human's express authorization of the exact text: https://github.com/radxa-pkg/aic8800/issues/109#issuecomment-7913715689 (no reply before posting). Revised from the 2026-12-10 version after checking that Radxa's `debian/copyright` lists `Files: src/*` as `License: GPL-2`, which literally includes the `fw/` binaries.

> @RadxaYuntian, a gentle follow-up. In #54 you checked with AIC that the driver source is GPL-2.0, thank you for that.
>
> One clarification would help: `debian/copyright` lists `Files: src/*` as `License: GPL-2`, which literally also covers the firmware binaries in `src/*/driver_fw/fw/`. Is that intended for the firmware too, or only for the driver source? Since there is no source for the firmware, distributions (and linux-firmware) would need a separate statement from AIC allowing redistribution in binary form.
>
> Any of these answers would help:
> - a short redistribution statement from AIC for the `fw/` files;
> - confirmation that it is not possible, so we can document it and stop asking;
> - or a pointer to the right contact at AIC.
>
> Thank you!

### Text B — Radxa forum topic

Title: AIC8800 Wi-Fi firmware: redistribution terms?

> Hi,
>
> We run the Cubie A7A on a mainline kernel with Debian 13. Wi-Fi (AIC8800D80, USB) works with the
> GPL-2.0 driver from radxa-pkg/aic8800, but we cannot ship the firmware files
> (`src/USB/driver_fw/fw/aic8800D80/`) in our packages, because they have no licence that allows
> redistribution.
>
> This was asked on GitHub (https://github.com/radxa-pkg/aic8800/issues/109) but has had no answer
> since October. Could someone at Radxa ask AIC for a short statement allowing binary
> redistribution, or tell us if that is not possible?
>
> It would let distributions (Debian, Armbian, linux-firmware) ship working Wi-Fi for this board
> out of the box.
>
> Thanks!

### Text C — e-mail to Radxa support

Subject: AIC8800 firmware redistribution licence (Cubie A7A)

> Hello,
>
> We are bringing up the Radxa Cubie A7A on a mainline Linux kernel. The Wi-Fi driver from
> radxa-pkg/aic8800 is GPL-2.0, as Radxa confirmed with AIC in GitHub issue #54. However, the
> firmware binaries in `src/*/driver_fw/fw/` have no licence, so Linux distributions cannot
> redistribute them.
>
> Could you forward this request to AIC (AICSemi)? We need a short written statement allowing
> redistribution of these firmware files in binary form, for example under terms similar to other
> files in linux-firmware. The public request is at
> https://github.com/radxa-pkg/aic8800/issues/109.
>
> Thank you,
> <human's full name>
