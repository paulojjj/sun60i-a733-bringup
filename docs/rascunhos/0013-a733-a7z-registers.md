# Draft 0013: A733 revision and pad voltage registers of our Cubie A7Z

Status: **NOT SENT**. Needs the human's review of the exact e-mail and express authorization (rule 4).

Reply-all to `<CAGb2v66SPP4rKPT6H4hLwH3kPUSO8VeX8jDAZ1wS0xRUOBWtkw@mail.gmail.com>` (Chen-Yu Tsai,
2026-12-26 00:34 +0900, "Please hold off on applying this"). Data: finding 0042. Thread read on 2026-12-25;
recheck right before sending. Issue #230.

## E-mail

```
Subject: Re: [PATCH] pinctrl: sunxi: Fix automatic voltage detection value on A733

Hi Chen-Yu,

On Fri, 25 Dec 2026 01:29:57 +0800, Chen-Yu Tsai wrote:
> Norman, Paulo, Enzo, Alastair: could you check VER_REG (0x03000024 with
> bit 15 set), GPIO_POW_VAL (0x02000048) and SGPIO_POW_VAL (0x07025348) on
> your A7S / A7A / A7Z / Orange Pi 4 Pro boards?

I now have a Cubie A7Z (V1.10) as well, and it is Rev A:

  VER_REG           0x03000024  0x19038100
  GPIO_POW_MOD_SEL  0x02000040  0x0aaaaaaa
  GPIO_POW_VAL      0x02000048  0x01044440
  SGPIO_POW_MOD_SEL 0x07025340  0x000aaaaa
  SGPIO_POW_VAL     0x07025348  0x00000005

Vinicius's A7Z is Rev B, so the board does not tell the revision.

This was read on v7.4 with your patch and regulator_ignore_unused:

  PD, PF, PH, PJ, VCC-IO  01  3.3 V
  PC, PE, PK              00  1.8 V
  PG                      00  1.8 V rail (BLDO5), but it was off

Without regulator_ignore_unused, PD and PJ read 00 once SWOUT1 has been
disabled (GPIO_POW_VAL 0x01004400).

SMCCC_SOC_ID may not help to get the revision: with the vendor firmware
on both my A7A and A7Z the kernel prints "ARCH_SOC_ID not implemented".

With your patch the SD card (PF) works on this board: the root file
system is on it.

Thanks,
Paulo
```
