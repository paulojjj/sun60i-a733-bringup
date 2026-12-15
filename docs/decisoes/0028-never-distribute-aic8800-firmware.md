# 0028 — We never distribute the AIC8800 firmware

Date: 2026-12-15. Status: **accepted** (human, chat, 2026-12-15, with the `wifi-link` floors RX 50 / TX 100 Mbit/s).
Decided by: the human (session of 2026-12-14, item "register the decision: we never distribute the
firmware"). Context: #61, #193, draft 0002, `packaging/README.md`.

## Decision

The project never ships the AIC8800 firmware files (`/lib/firmware/aic8800_fw/...`) in any form:
not in the repository, not in our `.deb` packages, not in release assets, not in a disk image, and
not in CI artifacts.

- Our `aic8800-usb-modules-<krel>` package contains only the GPL-2 driver modules and
  `Depends: aic8800-firmware`, which the user installs from Radxa's package (`scripts/mkdeb.py`,
  `scripts/build-aic8800.sh`, user guide §5).
- The user guide tells the user where to get Radxa's `aic8800-firmware` package; we do not mirror it.
- A ready-to-flash image (if the product owner ever wants one) must fetch the firmware on the user's
  board from Radxa's source, at install time, or leave Wi-Fi to a documented manual step. It does not
  embed the files.

## Why

- The firmware has no licence file. Radxa confirmed with AIC that the driver source is GPL-2, and that
  the firmware is not covered (radxa-pkg/aic8800#54, #25); our question about redistribution terms
  (radxa-pkg/aic8800#109, 2026-12-07) has no answer yet (draft 0002).
- Without explicit terms, redistribution is not allowed by default. The repository is public since
  2026-12-14, which makes any copy here a publication.

## What would change it

Written redistribution terms from AIC or Radxa (for example a `LICENCE` file in the firmware directory
or a reply in radxa-pkg/aic8800#109). Changing this decision then needs a new decision record approved by
the human.

## Checked on 2026-12-15

`git ls-files` has no firmware file; `scripts/build-aic8800.sh` and `scripts/mkdeb.py` do not copy
firmware; the CI uploads only `out/` (our kernel and module builds) and `logs/`. `lab/deploy-deb.sh`
installs Radxa's `aic8800-firmware_*.deb` only when the operator puts it next to our packages on the
lab machine; it never enters `out/`.
