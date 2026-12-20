# Draft 0009: reply to "[PATCH 3/3] arm64: dts: allwinner: cubie a7a: add SPI-NOR support"

Status: **WITHDRAWN, NOT SENT** (2026-12-20). The follow-up tests (finding 0038, boots 4-15) did not
reproduce the 40 MHz errors in three more boots (78 full reads); the only reproducible failure is at 24 MHz, a value
the series does not use. There is nothing reliable to report. Kept for the record.

Original status: DRAFT, NOT SENT. Needs the human's review and an express authorization for this exact
e-mail (rule 4). Issue #213, finding 0038.

Before sending:
1. Check the version Chen-Yu Tsai applied to `sunxi/dt-for-7.6` ("with some tweaks", 2026-12-20).
   If the frequency was already lowered, drop the proposal and keep only the data, or do not send.
2. Search lore again for a report of the same problem (`s:"spi-nor" AND s:a733`, `cubie a7a spi`),
   and check linux-next and sunxi/for-next for a later change to the Cubie A7A `flash@0` node.

Not ready to send (review 2026-12-20). Open alternatives and gaps, each to close or state:
- **Our patch queue**: the test kernel is trixie-rc3 (about 140 local patches, LAB clock/USB changes)
  + the series, not sunxi/for-next + the series alone. Retest on a clean base before claiming the
  series misbehaves.
- **One board** (V1.10): could be board-specific; say so explicitly.
- **Which read is right**: 8 MHz is stable, but its content was not checked against an independent
  reference (e.g. reading the flash on the BSP kernel).
- **One boot per frequency** for 24 and 8 MHz; repeat at least once.
- **25-39 MHz untested** (same half-cycle mode as 40 MHz): a faster clean value may exist; asking
  for 8 MHz (5x slower) without that data would be a weak proposal.
- **Driver-side alternative**: the sample-mode thresholds in spi-sun6i might be the real issue on
  this SoC; do not propose a DT value as the only fix.
- **Consequences** of a wrong report: maintainers' time, a needless fix on an applied patch, and the
  human's credibility (see the 2026-12-06 stmmac duplicate).

Reply to: `<20261217-a733-dma-spi-v1-3-6c4db198b44e@baylibre.com>`
To: Jerome Brunet; Cc: Chen-Yu Tsai, Jernej Skrabec, Samuel Holland, linux-sunxi, devicetree,
linux-arm-kernel (the thread's list).

---

Hi Jerome, Chen-Yu,

I tried this series on a Radxa Cubie A7A V1.10, on our board kernel (v7.4-rc6 with sunxi/for-next
c9700803, the base of the series, plus our local patches), and only read the flash.

The DMA controller probes and the flash is found (winbond w25q64dw, JEDEC ef6017, 8 MiB), but at
spi-max-frequency = 40 MHz the reads are not stable. Four full reads of the 8 MiB through
/dev/mtd0ro (64 KiB blocks) all have different md5 sums and differ from each other by 467 to 979
bytes. Two reads with 32-byte blocks (below the 64-byte FIFO, so without DMA) still differ by 29
bytes. The differences I looked at are single flipped bits.

With the same kernel and only spi-max-frequency changed in the DTB:
- 24 MHz: the flash is not detected, "unrecognized JEDEC id bytes: ff 60 1f 80 00 00";
- 8 MHz: six full reads are identical, about 970 kB/s.

The Radxa BSP device tree runs this flash at 8 MHz (spi-max-frequency and the controller
clock-frequency are both 0x7a1200), with allwinner,drive = <1> (20 mA) on PC2/PC3/PC4/PC12, the same nominal drive as this series.

Note that spi-sun6i uses the normal sample mode up to 24 MHz and the half-cycle delay mode up to
40 MHz, which would explain why 24 MHz fails on ID read while 40 MHz mostly works. I have not
tried other frequencies between 8 and 40 MHz.

Would 8 MHz, as in the vendor DT, be acceptable for the Cubie A7A node? I can test another value
if you have one in mind.

Thanks,
Paulo
