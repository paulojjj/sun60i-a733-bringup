# Draft 0011: Tested-by for "pinctrl: sunxi: Fix automatic voltage detection value on A733" (Cubie A7A)

Status: **SENT** 2026-12-24 after the human reviewed this exact e-mail and authorized it in chat (rule 4):
Message-ID `<20261224150329.30461-1-paulojjj@gmail.com>`, https://lore.kernel.org/r/20261224150329.30461-1-paulojjj@gmail.com (issue #228).

## Duplicate check (global rule), 2026-12-24

- `b4 mbox`: 1 message in the thread (the patch), no replies. `b4 am -c`: no newer revision.
- `drivers/pinctrl/sunxi/pinctrl-sunxi.c` still has 0x55555555 in mainline, linux-next (newest tag
  next-20261221) and linux-pinctrl `fixes` and `for-next`: the fix is not visible in any of them.
- Thread and revision check repeated right before sending: still no replies, no newer revision.

## Sending

Reply to `<20261221131357.2904549-1-wens@kernel.org>`, plain text, from
Paulo José Rolim Braga Filho <paulojjj@gmail.com>.
- To: Chen-Yu Tsai <wens@kernel.org>
- Cc: Linus Walleij <linusw@kernel.org>, Jernej Skrabec <jernej@kernel.org>, Samuel Holland
  <samuel@sholland.org>, Andre Przywara <andre.przywara@arm.com>, linux-gpio@vger.kernel.org,
  linux-sunxi@lists.linux.dev, linux-arm-kernel@lists.infradead.org

## E-mail

```
Subject: Re: [PATCH] pinctrl: sunxi: Fix automatic voltage detection value on A733

On Mon, 21 Dec 2026 21:13:56 +0800, Chen-Yu Tsai wrote:
> Write 0xaaaaaaaa (0b10 per bank) instead of 0x55555555 for
> BIAS_VOLTAGE_PIO_POW_AUTO. Hardware-tested on Radxa Cubie A7A (A733).

Thank you for this fix. It also cures the SPI-NOR on the 1.8 V bank PC
of my Radxa Cubie A7A (V1.10).

I compared two kernels that differ only by this patch, alternating them
over warm boots. Both are v7.4 + sunxi/for-next (c9700803) + Jerome's
A733 DMA/SPI v1 and other A733 series, with the same config and DTB.
Each boot reads the whole 8 MiB flash 6 times.

- spi-max-frequency lowered to 24 MHz, 10 boots each: without the patch
  the flash is never detected ("unrecognized JEDEC id bytes: ff f0 1f 80
  00 00"); with it, it is detected every time and all 60 reads are
  identical.
- 40 MHz, as in the SPI series, 2 boots each: without the patch 11 of 12
  reads are corrupted; with it all 12 are identical. This one is
  intermittent: I have also had clean boots at 40 MHz without the patch.

With the patch, the 3.3 V banks still work: SD card reads have no
errors, and Gigabit Ethernet runs at 938-939 Mbit/s in both directions.

Not tested: eMMC (none fitted), writes to the flash, and I did not read
the register back.

Tested-by: Paulo José Rolim Braga Filho <paulojjj@gmail.com> # Radxa Cubie A7A, SPI-NOR
```

## Notes for the human (not in the e-mail)

- Evidence: finding 0041 (`ab-1.log`, `ab-2.log`, `sd-eth.txt`). "Corrupted" means different from the
  image that every read with the patch returns.
- The clean 40 MHz boots without the patch are from 2026-12-20, finding 0038, on v7.4-rc6.
