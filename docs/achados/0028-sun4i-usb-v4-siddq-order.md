# 0028 — sun4i-usb v4 (Vinicius Pedrosa) on the Cubie A7A: no regression, failure not reproduced (M7 step 2)

Date: 2026-12-13/14. Board: Cubie A7A V1.10. Kernel r12 `7.4.0-rc6-a733bringup-r12+` (branch
`t/m7-step2-sun4i-usb-v4`): r11 (decision 0023) with "phy: sun4i-usb: A733 USB PHY binding and OTG
bus clock" v4 (`20261210112557.36960-1-vinicius.eduardo.pedrosa@gmail.com`) as `series.txt` item 11,
instead of profile 0014/0017 (Alastair D'Silva's USB 2.0 host v1). Data: `dados-m7-step2/`.

## Scope

- v4 changes the **sun4i-usb PHY** (`0x04100400`, EHCI/OHCI). It does **not** replace our LAB
  0040/0041, which act on the **DWC3 U2P0 PHY** (`0x06b00000`, finding 0021). Both stay in r12;
  `xhci1_hcrst_ms` was 0.2 on every checked boot.
- On the A7A only PHY1 is used (EHCI1/OHCI1 = USB 2 pair of the lower USB-A); EHCI0/OHCI0 are
  disabled, so v4 3/3 (PHY0 OTG bus clock) is not exercised.
- Device: Kingston DataTraveler 2.0 (13fe:1d00) moved by the human to the lower USB-A port.

## The first A/B tests did not test the order

LAB switch `phy_sun4i_usb.lab_siddq_late` (`patches-lab/m7-step2/`) restores the old order (SIDDQ
cleared after the PHY reset) on the same kernel. The first runs (v4 58/58 vs old 57/57 warm reboots,
200/200 vs 200/200 rebind cycles) were all clean, and both were meaningless:

- the vendor U-Boot runs `usb start` on every boot (`boot_targets` has `usb0` before `mmc0`,
  finding 0003) and leaves SIDDQ cleared: a LAB log in `phy_init` read `HCI_PHY_CTL = 0x34810`
  (bit 3 = 0) at boot;
- `sun4i_usb_phy_exit()` never sets the `HCI_PHY_CTL` SIDDQ bit again, so rebind cycles also start
  with SIDDQ = 0.

Clearing an already clear bit before or after the reset is the same operation.

## Valid runs (SIDDQ = 1 at `phy_init`)

| Run | v4 order | old order | Data |
|---|---|---|---|
| rebind cycles with `lab_siddq_por=1` (SIDDQ set and PHY reset asserted before each init; readback `0x34818`) | 200/200 | 200/200 | `20261214-ehci1-ab-por` |
| warm reboots with no USB in U-Boot (`console.py --uboot "setenv boot_targets mmc0; boot"`, nothing saved); `HCI_PHY_CTL = 0x34818` at init on every checked boot | 60/60 | 56/56 | `20261214-102912-reboot-reboot` |

OK = the stick on EHCI1 at 480M, 0 enumeration errors on EHCI1/OHCI1, no fallback to OHCI1. The
4 missing old-order boots are serial-harness losses (#159); results were taken from `serial.log`.

## Conclusion

No regression with v4, and the failure v4 2/3 fixes (USB1 device falling back to OHCI at full speed,
-62; 1 in 31 warm boots on Vinicius' A7Z) **did not reproduce** on this board with the old order,
even from the power-on SIDDQ state. With his rate, 56 clean boots alone happen ~16 % of the time;
with the 200 rebind cycles it is under 0.1 %, but a rebind is not a boot. Differences left: device
(onboard Wi-Fi on his board vs a flash drive), board (A7Z vs A7A), cold boots (not done).

Decision (human, 2026-12-14): **no Tested-by e-mail** without reproducing the failure; draft 0004
stays unsent. Possible later note to Vinicius: on the A7A the vendor U-Boot clears SIDDQ, and from
SIDDQ = 1 the old order did not fail here.

## Test lessons (memory `boas-praticas-teste-kernel`)

- Read the starting hardware state before an A/B test; identical 100 % results on both sides are a
  reason to suspect the test.
- The vendor U-Boot's USB scan changes the USB PHY state Linux starts from; `--uboot` removes it
  per boot without writing the environment.

## Tools

- `lab/console.py boot --uboot "<cmds>"`: Ctrl-C after the U-Boot banner, per-boot commands.
- `lab/run-reboot.sh`: `SOFT=1` (software reboots, no plug, SSH reboot if the serial command is
  lost), `ENTRY_B_LABEL` (alternate entries), `UBOOT_CMD`.
- `lab/testes/boot-check.sh`: EHCI1/OHCI1 devices and errors, `lab_siddq_late`, `HCI_PHY_CTL` at init.
- `lab/testes/ehci1-ab.sh`: A/B rebind cycles.
- Board state after the runs: restored to the packaged r12 Image and the
  `trixie-pkg-late` entry removed (2026-12-14).
