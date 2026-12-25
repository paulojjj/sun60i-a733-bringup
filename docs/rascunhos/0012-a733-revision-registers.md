# Draft 0012: A733 revision and pad voltage registers of our Cubie A7A

Status: **SENT** 2026-12-25 after the human reviewed this exact e-mail and authorized it in chat (rule 4):
Message-ID `<20261225125156.9655-1-paulojjj@gmail.com>`, https://lore.kernel.org/r/20261225125156.9655-1-paulojjj@gmail.com (issue #230). Thread rechecked right before
sending: no messages newer than the one answered and Vinicius Pedrosa's of 2026-12-24.

Reply-all to `<CAGb2v64589urv4Uwek-i_j_7ZZWysQRos6d2joO9-Bi0vN+G1Q@mail.gmail.com>`. Data: finding 0041.

## E-mail

```
Subject: Re: [PATCH] pinctrl: sunxi: Fix automatic voltage detection value on A733

Hi Chen-Yu,

On Fri, 25 Dec 2026 01:29:57 +0800, Chen-Yu Tsai wrote:
> Norman, Paulo, Enzo, Alastair: could you check VER_REG (0x03000024 with
> bit 15 set), GPIO_POW_VAL (0x02000048) and SGPIO_POW_VAL (0x07025348) on
> your A7S / A7A / A7Z / Orange Pi 4 Pro boards?

My Cubie A7A (V1.10) is Rev A as well, and matches yours:

  VER_REG           0x03000024  0x19038100
  GPIO_POW_MOD_SEL  0x02000040  0x05555555
  GPIO_POW_VAL      0x02000048  0x01045440
  SGPIO_POW_MOD_SEL 0x07025340  0x00055555
  SGPIO_POW_VAL     0x07025348  0x00000005

This was read on v7.4 without your patch, hence the 0b01 fields.

My SPI-NOR results agree with your Rev A table for PC: failures at 0b01,
no failures at 0b10. So please take my Tested-by as covering Rev A only.

I am happy to test a revision-aware version on this board.

Thanks,
Paulo
```
