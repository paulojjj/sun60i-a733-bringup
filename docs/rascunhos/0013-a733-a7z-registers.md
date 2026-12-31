# Draft 0013: A733 revision and pad voltage registers of our Cubie A7Z

Status: **SENT** 2026-12-25 after the human reviewed this exact e-mail and authorized it in chat (rule 4):
Message-ID `<20261225181426.16662-1-paulojjj@gmail.com>`,
https://lore.kernel.org/r/20261225181426.16662-1-paulojjj@gmail.com (issue #230).

Reply-all to `<CAGb2v66SPP4rKPT6H4hLwH3kPUSO8VeX8jDAZ1wS0xRUOBWtkw@mail.gmail.com>` (Chen-Yu Tsai,
2026-12-26 00:34 +0900, "Please hold off on applying this"). Data: finding 0042. Thread rechecked right before
sending: no new messages.

## E-mail

```
Subject: Re: [PATCH] pinctrl: sunxi: Fix automatic voltage detection value on A733

Hi Chen-Yu,

On Sat, 26 Dec 2026 00:34:30 +0900, Chen-Yu Tsai wrote:
> Good news is that my coding agent seems to have figured out a pattern in
> the values of GPIO_POW_VAL and SGPIO_POW_VAL that can be used to determine
> the revision. I'll send a new version next week.

Here is one more data point to check that pattern against. I now have a
Cubie A7Z (V1.10) as well, and unlike Vinicius's it is Rev A:

  VER_REG           0x03000024  0x19038100
  GPIO_POW_MOD_SEL  0x02000040  0x0aaaaaaa
  GPIO_POW_VAL      0x02000048  0x01044440
  SGPIO_POW_MOD_SEL 0x07025340  0x000aaaaa
  SGPIO_POW_VAL     0x07025348  0x00000005

Read once on v7.4 + sunxi/for-next with your patch and other A733 series,
booted with regulator_ignore_unused:

  PD, PF, PH, PJ, VCC-IO  01  3.3 V
  PC, PE, PK              00  1.8 V
  PG                      00  supply (BLDO5, 1.8 V) was off

On another boot, without regulator_ignore_unused, GPIO_POW_VAL was
0x01004400 after the regulator core had disabled the unused supplies: PD
and PJ (SWOUT1, 3.3 V) then read 00. So on this board 00 can also mean
that the bank has no supply.

The board runs from the SD card (PF) with your patch.

I can test the new version on both boards, but both are Rev A.

Thanks,
Paulo
```

To: Chen-Yu Tsai. Cc: as draft 0012 (Linus Walleij, Enzo Adriano, Jernej Skrabec, Samuel Holland, Andre
Przywara, Norman Herms, Vinicius Pedrosa, Alastair D'Silva, linux-gpio, linux-sunxi, linux-arm-kernel), plus
Daniel Golle.
