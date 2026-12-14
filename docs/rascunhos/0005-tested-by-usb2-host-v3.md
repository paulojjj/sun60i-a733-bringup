# Draft 0005: Tested-by for "Add Allwinner A733 USB 2.0 host support" v3 (Cubie A7A)

Status: **SENT** 2026-12-14 after the human reviewed this exact e-mail and authorized it in chat (rule 4): Message-ID `<20261214212513.6929-1-paulojjj@gmail.com>`, https://lore.kernel.org/r/20261214212513.6929-1-paulojjj@gmail.com (issue #181).

## Duplicate check (global rule), 2026-12-14

- `b4 am -c`: no revision newer than v3. Thread (`b4 mbox`, 12 messages): cover + 8 patches,
  sashiko-bot on 0/8 and 1/8, Enzo Adriano on 7/8 (A7S schematic review, compile/dtbs only, "did not
  boot or hardware-test"). No Tested-by from a Radxa board; the cover says the A7A/A7S/A7Z patches
  are compile-tested only.
- Not repeated here: the `usb1_vbus-supply` DTC W=2 warning (already reported by Enzo).

## Sending

Reply to the cover letter `<20261213013127.3204917-1-alastair@d-silva.org>` with reply-all
(To: Alastair D'Silva; Cc: everyone on the cover, as listed by `b4 mbox`), plain text, from
Paulo José Rolim Braga Filho <paulojjj@gmail.com>.

## E-mail

```
Subject: Re: [PATCH v3 0/8] Add Allwinner A733 USB 2.0 host support

On Sun, 13 Dec 2026 12:31:19 +1100, Alastair D'Silva wrote:
> This series adds USB 2.0 host support (EHCI and OHCI) for the Allwinner
> A733 (sun60i-a733) SoC and enables USB1 on the Xunlong OrangePi 4 Pro
> and Radxa Cubie A7A, A7S, and A7Z.

I booted patches 1-4 and 6 on a Radxa Cubie A7A (V1.10), on top of
v7.4-rc6 + sunxi/for-next (c9700803) + Vinicius' sun4i-usb v4 and the
other A733 series this needs.

- A USB 2.0 flash drive in the lower USB-A port enumerates on ehci1 at
  480M, with no enumeration errors on ehci1/ohci1 and no
  clk_ignore_unused, on 3 warm boots.
- 150 ehci1/ohci1 unbind/rebind cycles: the drive came back at 480M
  every time.
- With ehci1 and ohci1 unbound, mbus-msi-lite2 drops to an enable count
  of 0 and usb1-vbus is disabled (PL2 reads low); both come back on
  rebind. So the host controllers do hold the clock, and 6/8 switches
  the port's VBUS.
- PL2 for the lower port matches the board schematic (V1.10, page 14:
  USB0-DRVVBUS -> SGM2576 -> VBUS of the lower USB-A port, whose USB 2.0
  pair is USB1).

Not tested: cold boots, a full/low-speed device on ohci1, and the
A7S/A7Z/OrangePi patches.

For patches 1-4 and 6:
Tested-by: Paulo José Rolim Braga Filho <paulojjj@gmail.com> # Radxa Cubie A7A
```

## Notes for the human (not in the e-mail)

- The upper USB-A port and J4 (PM5 switch) are behind the on-board hub on the DWC3; 6/8 rightly
  leaves them out. We keep PM5 as LAB 0042 until a DWC3/hub board enable exists.
- The cmdline has no `clk_ignore_unused`, but our kernel has other LAB patches (CPU PLL, DWC3);
  they are not on the USB 2.0 host path.
- Our never-posted profile 0020 (with your SoB) is superseded by 6/8 for PL2/EHCI1/OHCI1.
