# Draft 0019: follow-ups on the Radxa and Armbian forums

Status: **posted by the human** on 2026-12-31, both identical to the texts below (compared with the public pages):
- Radxa: https://forum.radxa.com/t/31924/4 (12:52 UTC)
- Armbian: https://forum.armbian.com/topic/63529-radxa-cubie-a7a-allwinner-a733-on-a-mainline-based-74-kernel-status-report/#comment-246085 (12:53 UTC)

Issues #57, #64.

## Checks (2026-12-31)

- Radxa t/31924: 3 posts, the last one is ours (2026-12-07). Armbian t/63529: only our report, no replies.
- A reminder of the ELDO1 question was planned, but the question is solved: the Cubie A7A device tree in
  Linus' tree gives eldo1 870000-1120000 uV ("range covers both single and dual power rail operation"),
  which contains the 1.075 V set by boot0. So the text closes the topic instead of asking again.
- Firmware licence: draft 0018 and radxa-pkg/aic8800#109, comment 8244009894. The Armbian report says that
  there is no licence yet, which is outdated.
- Cubie A7Z: finding 0042. The board has 1 GB of RAM, PCB V1.10.
- A second agent checked both texts; its wording fixes are applied.
- We keep not shipping the firmware (decision 0028).

## A. Radxa, reply in https://forum.radxa.com/t/31924

```
A short update for anyone who finds this topic: the ELDO1 question is solved on the Linux side. The Cubie A7A device tree now in Linus' tree (merged after 7.4) does not fix ELDO1 at 0.9 V, as the earlier version did. It allows 0.87 V to 1.12 V, to cover both single and dual rail operation. The 1.075 V set by boot0 on my board is inside that range, so Linux should leave it as it is. I read this in the code; my own tests used a fixed voltage.

Thanks for the explanation about the nominal value!
```

## B. Armbian, reply in https://forum.armbian.com/topic/63529-radxa-cubie-a7a-allwinner-a733-on-a-mainline-based-74-kernel-status-report/

```
Two updates to my report:

- Wi-Fi firmware licence: this is solved for the USB files. AIC confirmed that the AIC8800D80 USB firmware in Radxa's package (15 files, identified by SHA-256) may be redistributed unchanged under LICENSE.aic, the licence already used in linux-firmware. This covers only those exact files, so a newer firmware version would need a new confirmation. Confirmation and hash list: https://github.com/radxa-pkg/aic8800/issues/109#issuecomment-8244009894

- Cubie A7Z: the same kernel tree now also boots on a Cubie A7Z (V1.10, 1 GB), headless, from microSD, with Wi-Fi working. It needs local patches from my repository: one powers the Wi-Fi, another reboots through the watchdog, because the normal reboot hangs. Avoid earlycon: in my tests 7 of 30 boots hung with it, and none of 30 without it. There is no CPU frequency scaling yet. I have not tested HDMI, PCIe or USB-C there, and it has not had long stability tests.
```

## Correction of text B (2026-12-31)

"This is solved" was too strong: Radxa does not consider its package covered (draft 0018). The human edited the
Armbian post; the public page was compared with this text and is identical:

```
Two updates to my report:

- Wi-Fi firmware licence (corrected, I first wrote that this was solved): AIC confirmed that the AIC8800D80 USB firmware in Radxa's package (15 files, identified by SHA-256) may be redistributed unchanged under LICENSE.aic, the licence already used in linux-firmware. Radxa says that the files in its package came from a different channel, so the linux-firmware licence does not cover them, and that it cannot change their licence without AIC's permission. It suggests taking the firmware from upstream instead, but linux-firmware currently lists only SDIO Wi-Fi firmware for this chip, not USB. So I still do not redistribute the firmware. Both statements are here: https://github.com/radxa-pkg/aic8800/issues/109

- Cubie A7Z: the same kernel tree now also boots on a Cubie A7Z (V1.10, 1 GB), headless, from microSD, with Wi-Fi working. It needs local patches from my repository: one powers the Wi-Fi, another reboots through the watchdog, because the normal reboot hangs. Avoid earlycon: in my tests 7 of 30 boots hung with it, and none of 30 without it. There is no CPU frequency scaling yet. I have not tested HDMI, PCIe or USB-C there, and it has not had long stability tests.
```
