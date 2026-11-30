# VBUS of the Cubie A7A USB-A ports (issue #22, finding 0009)

- `cubie-a7a-usb-vbus.dts-frag`: the LAB fragment that was tested on the board (entry `teste-usbvbus`,
  2026-11-30, 4 USB-A ports ok).
- `0001-arm64-dts-allwinner-sun60i-a733-cubie-a7a-enable-USB.patch`: the same change in upstream
  format (English). Reviewed with `checkpatch --strict` and `dtbs_check`.
  - **Base:** base B (patches 0001–0006) + Alastair D'Silva's series for PCIe
    (`20261125062948.1234677-1-alastair@d-silva.org`), USB 3.0 (`20261127073231.1776847-1-…`, without
    7/11) and USB 2.0 host (`20261127100808.2292229-1-alastair@d-silva.org`, which creates `usbphy`,
    `ehci1`, `ohci1`). Worktree `../wt/vbus`, branch `t22/usb-vbus` (commit 7b4d1f048).
  - To build, a LAB commit was needed that swaps `&serdes_syscon` for `&serdes` in the dtsi (the
    USB 3.0 and PCIe series use different names). It is not part of the patch.
  - `checkpatch --strict`: only the expected `Assisted-by` warning and error.
  - `dtbs_check`: 2 warnings that already existed before (combophy0 and serdes-syscon schemas, from
    Alastair's series). No new warnings.
  - The generated DTB differs from the tested DTB only in the LAB parts (Wi-Fi regulators,
    DWC3/combophy); the VBUS part is identical (normalized diff).
  - Without the DWC3 LAB, the ports behind the hub (top USB-A and J4) do not enumerate on the clean tree:
    DWC3 still depends on the hacks from finding 0008. The patch describes the right hardware regardless.
- `Signed-off-by`: the human's, added at their request on 2026-11-30. **Review before sending.**
  Sending to the lists = human gate (no agent sends).

## Review of PR #24 (2026-11-30)

- Message fixed (`../wt/vbus` @ 3acef6f20): the test was on a LAB kernel that also enables DWC3;
  the dependency on Alastair D'Silva's USB 2.0 host series is declared below the `---` of the patch.
- `dtbs_check` output before/after in `dtbs_check.txt` (the 2 warnings already existed).
