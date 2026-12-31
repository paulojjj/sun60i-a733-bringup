# Draft 0010: ask AIC whether LICENSE.aic also covers the AIC8800D80 USB firmware

Status: **SENT** 2026-12-22 20:01 -0300 (private e-mail, `git send-email`, SMTP 250), Message-ID `<20261222230129.28455-1-paulojjj@gmail.com>`, after the human reviewed the exact text and gave an express authorization in the chat. **Answered**: AIC confirmed the licence on 2026-12-30, see draft 0018. Original status: draft; needed the human's review and an express authorization for
this exact e-mail (rules 2 and 4). Issue #61. Context: `docs/upstream-state.md`, Wi-Fi section.

## Why this e-mail

- Radxa replied on `radxa-pkg/aic8800#109` (2026-12-22) that the licence "is a mess" and pointed to
  the upstream driver. It gave no licence of its own.
- AIC already published a redistribution licence: `LICENSES/LICENSE.aic` in linux-firmware (MR !1301,
  merged 2026-10-12; MR !1380, merged 2026-11-14). It covers only the files listed in `WHENCE`: the
  AIC8800D80 U02 Bluetooth files, the SDIO Wi-Fi firmware and the D80N files.
- The Cubie A7A uses the **USB** AIC8800D80. The Wi-Fi firmware in Radxa's package is a different
  binary (sha256 comparison, 2026-12-22; only `fw_adid_8800d80_u02.bin` is identical). So the
  firmware we actually load has no published licence.
- Precise question for the people who can answer it: does `LICENSE.aic` also apply to the USB
  files, and does AIC plan to submit them?

## Checks done before writing (global rule: search first)

- linux-firmware `main` (2026-12-22): `aic/aic8800d80/` and `aic/aic8800d80n/` present; no USB
  files; no open MR for USB files (MR search "aic8800": !1380 merged, !1301 merged, !1253 open draft
  for the BT files only).
- linux-wireless v6 thread (8 messages) and v5 thread (14 messages), both fetched with `b4 mbox`
  on 2026-12-22: nobody asked about the licence of the USB firmware or about USB plans. In v5,
  Louis-Rémi Babé reported a monitor-mode bug found on an AIC8800D80 USB dongle with the
  out-of-tree USB driver; it is a code review point, not this question.
- `radxa-pkg/aic8800` issues #25, #30, #54, #109: none answers this.

## Courtesy and good practice

- Private e-mail to the series author, not a reply on the linux-wireless review thread: the
  question is about USB firmware, outside the scope of an SDIO driver review, and would add noise
  for the reviewers.
- Thank them for the work already done (driver series and linux-firmware submission).
- One short e-mail, two questions, no pressure, no deadline; offer something useful (testing on
  real USB hardware).
- Plain text, no HTML, no attachments, interleaved replies if they answer.
- Every claim below was verified on 2026-12-22 (file hashes and `fw_patch` build strings
  recomputed from linux-firmware `main` and radxa-pkg/aic8800 commit `d0b8883c`).

## Alternatives (pick one)

1. **Private e-mail to Zhirun Liu, Cc Yanli Yang** (recommended; below). They are the author and the
   submitter of the driver and the linux-firmware MRs.
2. **Comment on linux-firmware MR !1253** (still open, AIC's own BT draft). Public, but the MR is
   about BT files only; less fitting.
3. **Wait** until AIC posts a USB driver or USB firmware. Costs nothing, but no date is known and
   AIC did not answer the upstream question on `#30`.

Consequence if sent and not answered: nothing changes for the project (we keep using Radxa's
package, which we do not redistribute ourselves).

## E-mail

```
To: Zhirun Liu <zhirunliu@aicsemi.com>
Cc: Yanli Yang <yanli.yang@bedmex.com>
Subject: AIC8800D80 USB firmware: does LICENSE.aic also apply?

Hello Zhirun, hello Yanli,

Thank you for the work on the AIC8800D80 support in mainline: the
SDIO driver series on linux-wireless and the firmware files you added
to linux-firmware with LICENSES/LICENSE.aic. That licence is exactly
what distributions need.

I am working on mainline Linux support for the Radxa Cubie A7A board
(Allwinner A733), which has the AIC8800D80 on USB. Today we use the
out-of-tree USB driver and the firmware from Radxa's package
(github.com/radxa-pkg/aic8800, src/USB/driver_fw/fw/aic8800D80/).

I compared those files with linux-firmware. Only
fw_adid_8800d80_u02.bin is identical. The USB Wi-Fi files
fmacfw_8800d80_u02.bin, fw_patch_8800d80_u02.bin and
fw_patch_table_8800d80_u02.bin are different builds, and others,
such as fw_patch_8800d80_u02_ext0.bin, are not in linux-firmware.
So they are not covered by the WHENCE entries.

May I ask two questions?

1. Does LICENSE.aic also apply to the AIC8800D80 USB firmware files
   as shipped by Radxa?
2. Does AIC plan to submit the USB firmware (and a USB variant of the
   driver) upstream at some point?

If a USB variant is posted, I would be glad to test it on the Cubie
A7A and report the results on the list.

Thank you for your time.

Best regards,
Paulo José Rolim Braga Filho
```
