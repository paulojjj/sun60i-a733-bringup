# Draft 0018: publish AIC's confirmation of the USB firmware licence (radxa-pkg/aic8800#109)

Status: **posted** 2026-12-31 with the human's express authorization of the exact text:
https://github.com/radxa-pkg/aic8800/issues/109#issuecomment-8244009894
Issue #61. Follows draft 0010.

## Background

- 2026-12-29: the list of the 15 SHA-256 hashes was sent to AIC by private e-mail, with the human's
  authorization (Message-ID `<20261229225117.4727-1-paulojjj@gmail.com>`).
- 2026-12-30: Zhirun Liu (AIC) confirmed that these exact files may be redistributed unchanged under
  `LICENSE.aic`, and allowed the confirmation to be quoted in public with the hash list. The rest of the
  conversation is private and is not reproduced here.

## Checks (2026-12-31)

- The 15 hashes in AIC's reply are identical to the files of radxa-pkg/aic8800 tag
  `5.0+git20260123.5f7be68d-12` (`sha256sum`, no difference). It is still the newest release.
- `LICENSE.aic` in linux-firmware `main` was read again.
- SDIO files of issue #109 (commit `fc7cbdd1`): 2 of the 6 listed files have a hash in the confirmed list
  (`fw_adid_8800d80_u02.bin`, `aic_userconfig_8800d80.txt`). In linux-firmware only
  `fw_adid_8800d80_u02.bin` is identical.
- The same 6 SDIO files at tag `-12`: 5 have a hash in the confirmed list, `fmacfw_8800d80_u02.bin` does not.
- A second agent checked the text; its two wording fixes are applied.
- #109 was read again: 3 comments, the last one from 2026-12-22; nobody has posted these terms.

## Comment

AIC has confirmed the redistribution terms for the **USB** AIC8800D80 firmware in this repository, and allowed me to quote the confirmation here. Many thanks to Zhirun Liu and the AIC Semiconductor team.

From Zhirun Liu (AIC Semiconductor), by e-mail, 2026-12-30:

> We confirm that the files you listed with the provided SHA-256 checksums for AIC8800D80 USB firmware and configuration files may be redistributed unchanged in binary form under the same LICENSE.aic terms that we used for the previously submitted SDIO firmware in linux-firmware. This permission applies exclusively to these exact files matching the listed SHA-256 digests.

The licence text is [`LICENSES/LICENSE.aic`](https://gitlab.com/kernel-firmware/linux-firmware/-/blob/main/LICENSES/LICENSE.aic) in linux-firmware.

The list has the 15 files of `src/USB/driver_fw/fw/aic8800D80/` at tag `5.0+git20260123.5f7be68d-12`:

```
a21645878dd5a065c48eaf4aee36349d214fd43e530a47af23973e5e81b9904a  aic_powerlimit_8800d80.txt
56c039d10af63c888b18890f508968a143f034de279fd2c4ec7ee65133e3dbdb  aic_userconfig_8800d80.txt
4ede0b9c1a224aca0d37de4968d8b034c07629b2d77eaaa91a4d2103d56879b6  calibmode_8800d80.bin
c5c8c774dfae93aed71f8da7489e35159192135e4929591ea8a945b76deba6bd  fmacfw_8800d80_h_u02.bin
bb5a851f5cb397eb56c4f7c27cb2a4e187f57842a77f064a0ddccb4355d0c525  fmacfw_8800d80_h_u02_ipc.bin
23f2bed2ac0e8f7bda8f36df7defd30d9b928c97867f6f0f01f28d89dd78d670  fmacfw_8800d80_u02.bin
a6964c67f3b38a6fda6655cf3fbbc55b0cd3e2928c9933f1ac09dbf05c723707  fmacfw_8800d80_u02_ipc.bin
a526cbd02fcdc495f049f3ad6b5933cb08cd984b16790c716a060d582fee1a56  fw_adid_8800d80_u02.bin
9cc0dde69252c2f9ed281195a638878991cc54d88c86bbbbed89d64ab9fc7317  fw_ble_scan_ad_filter.bin
f0e2f5bbc17bc327ca7f1574ff55370dfd863d931514347bb4abc18a74f6218f  fw_patch_8800d80_u02.bin
ca738f5ea5aca6021c4f48b60ff35e835dfdaf072a8490e3ba8ba0a42440e3e5  fw_patch_8800d80_u02_ext0.bin
3e3f966e18610f5cb154a47a884c8a805e9307223df3e17a703582778f162337  fw_patch_8800d80_u04.bin
9decb77435b7e9713e33e32da483d683b7329ed93b672b2d1b134031d7da5f67  fw_patch_table_8800d80_u02.bin
6d7862576f665aa4a73ae4728ff418870c784fc6e2b965ed0417396fd7d5d9e2  fw_patch_table_8800d80_u04.bin
5abae35d6718d031f93ae8287d008b6b9ee9504c47dd212239907e30c006bba8  lmacfw_rf_8800d80_u02.bin
```

@morre95, for the SDIO files in your question (commit `fc7cbdd1`), I compared the SHA-256 hashes. Only `fw_adid_8800d80_u02.bin` and `aic_userconfig_8800d80.txt` are identical to files in this list, so this confirmation does not cover the other four. At tag `5.0+git20260123.5f7be68d-12`, five of your six SDIO files have hashes in this list; only `fmacfw_8800d80_u02.bin` does not. linux-firmware also has SDIO files under `LICENSE.aic` in [`aic/aic8800d80/`](https://gitlab.com/kernel-firmware/linux-firmware/-/tree/main/aic/aic8800d80), but only `fw_adid_8800d80_u02.bin` there is identical to yours, and there is no `fw_patch_8800d80_u02_ext0.bin`. I have not tested those files with the driver from this repository.

@RadxaYuntian, `LICENSE.aic` asks that its notice and text are kept with the files, so it may be useful to add a copy next to these files and an entry in `debian/copyright`. I can prepare a small pull request if you would like that.

## Answer from Radxa and our reply (2026-12-31)

RadxaYuntian answered (https://github.com/radxa-pkg/aic8800/issues/109#issuecomment-8246333146): the files in the package came from a different channel, so the
linux-firmware licence does not cover them even when they are identical, and Radxa cannot change their licence
unless AIC explicitly allows it.

What was too much in our comment: the suggestion to add the licence to the package, after Radxa had already
recommended the upstream driver, and the SDIO comparison, which could be read as a permission. Our reply, checked by a
second agent and posted with the human's authorization of the exact text (https://github.com/radxa-pkg/aic8800/issues/109#issuecomment-8262531678):

```
@RadxaYuntian, thank you for explaining, and sorry for insisting on this. I understand that you cannot change the licence of these files without explicit permission from AIC, so please disregard my suggestion and the offer of a pull request.

Two clarifications to my comment above, for other readers:

- AIC's confirmation is about the USB files only. My comparison of the SDIO files only shows which hashes are the same. Please do not read it as a permission for the SDIO files.
- I checked linux-firmware today: for the AIC8800D80 it lists SDIO Wi-Fi firmware and Bluetooth files, but no USB Wi-Fi firmware.
```
