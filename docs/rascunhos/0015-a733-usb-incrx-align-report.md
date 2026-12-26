# Draft 0015 — A733 USB PHY: INCRx alignment bit and slow bulk OUT (reply to Vinicius Pedrosa's v4 2/3)

Status: **ON HOLD, do not send** (2026-12-26). The check of the text before sending found that the H6 V200 (pp. 863-864) and A64
user manuals say of bit 8: "This bit must enable if any bit of 11:9 is enabled". The slow send is consistent with what they
say of the bit, though the exact mechanism is not known, and the change suggested below goes against those manuals. The right fix is aligned
buffers in the out-of-tree Wi-Fi driver. The sentence about documentation in the e-mail is also wrong: it exists for older SoCs.

## Search for an existing fix, 2026-12-26

| Where | Result |
|---|---|
| mainline master, linux-phy `next` and `fixes`, linux-next (`phy-sun4i-usb.c`) | bit 8 still set for every SoC; no A733 entry in this file yet |
| linux-sunxi archive, whole (29,598 messages since 2021-03) | no message about the bit's effect or about slow USB with unaligned buffers on Allwinner |
| linux-phy archive, whole (41,814 messages since 2021-02) | same; the bit appears only in moved or refactored code and in Exynos patches |
| patchwork, linux-usb, linux-phy, linux-arm-kernel since 2026-06 (names only) | nothing related |

The archives were cloned with git (`https://lore.kernel.org/<list>/0`) and every body was searched for the bit names,
`passby`, and slow, burst or alignment next to usb, ehci or ohci. Not covered: linux-usb bodies, anything before 2021.

## Why a reply and not a patch

The A733 entry (`sun60i_a733_cfg`) is added by Vinicius's series, still under review:
`<20261210112557.36960-3-vinicius.eduardo.pedrosa@gmail.com>`. A separate patch would have no base in the phy tree. He has
an A7Z with the same Wi-Fi module and can check the result.

## Before sending (old plan, void while the draft is on hold)

- [ ] A7A (looked at on 2026-12-26, read-only): its Wi-Fi is behind the DWC3, which this bit does not affect. EHCI1 only has
      the bottom USB-A port, where the flash drive runs at SuperSpeed on the DWC3, so EHCI1 has no device now. A test
      there checks for regressions only, not this effect. Left for the A7A's next kernel; the e-mail says it covers one A7Z.
- [ ] A second kind of USB device, if one is at hand.
- [ ] Repeat the search and check for a v5 of the series.
- [ ] Human review and authorization.

## E-mail (plain text, reply to v4 2/3)

- In-Reply-To: `<20261210112557.36960-3-vinicius.eduardo.pedrosa@gmail.com>`
- From: Paulo José Rolim Braga Filho <paulojjj@gmail.com>
- To: Vinicius Pedrosa
- Cc: Vinod Koul, Neil Armstrong, Manivannan Sadhasivam (kernel.org), Chen-Yu Tsai, Jernej Skrabec, Samuel Holland, Alastair
  D'Silva, linux-phy, linux-arm-kernel, linux-sunxi, linux-kernel (without the devicetree people and list: no binding here)

```
Subject: Re: [PATCH v4 2/3] phy: sun4i-usb: clear SIDDQ before the PHY reset on A733

Hi Vinicius,

While testing USB1 on my Cubie A7Z (V1.10) with your v4 applied, I found
something that may concern the new A733 config. It is not a problem in
this patch.

TCP transmit over the onboard AIC8800 is limited to 92 Mbit/s, against
about 230 Mbit/s on the vendor kernel. The cause seems to be
SUNXI_AHB_INCRX_ALIGN_EN (bit 8), which sun4i_usb_phy_passby() sets for
all SoCs: with it, bulk OUT is slow when the buffer does not start at a
multiple of 16 bytes. The out-of-tree AIC8800 driver sends TCP frames
from such addresses.

The kernel is v7.4 with your v4, Alastair's USB 2.0 host v3 and some
other A733 patches. TCP transmit with iperf3, with a Wi-Fi driver changed
to place each buffer at a chosen offset:

  offsets 0, 16, 32, 48, 64:                225-235 Mbit/s
  offsets 1, 4, 8, 12, 20, 24, 40, 56:       91-92 Mbit/s

With the unmodified driver (buffers at 8 modulo 16):

  PMU bits 0x701 (current):         92 Mbit/s
  PMU bits 0x601 (bit 8 clear):    231, 233 Mbit/s

With only bit 8 left out for the A733, two boots, and one boot of the
kernel without that change in between: 222-226 Mbit/s against 91-92.
Receive was 246-255 against 258-266 Mbit/s, too few runs to tell if that
is a real drop. Three transfers of 400 MB from the board had the right
checksum.

The vendor kernel sets the bit too, but all its transmit buffers were
aligned to 64 bytes in my trace, so it would not show there.

I only tested this Wi-Fi module on one A7Z, and I have not seen any
documentation for the bit on the A733. Could you check whether you see
the same on your board? If so, would you prefer to leave the bit out in
the A733 config in this series, or should I send a patch on top?

Thanks,
Paulo
```
