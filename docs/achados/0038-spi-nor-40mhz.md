# 0038: Cubie A7A SPI-NOR at 40 MHz returns flipped bits; 8 MHz reads are stable (#213)

Date: 2026-12-20. Series under test: Jerome Brunet, "arm64: dts: allwinner: a733: Add DMA and SPI
support" v1 (`<20261217-a733-dma-spi-v1-0-6c4db198b44e@baylibre.com>`), 3/3 enables the SPI-NOR of
the Cubie A7A at `spi-max-frequency = <40000000>`. Chen-Yu Tsai applied it "with some tweaks" to
`sunxi/dt-for-7.6` on 2026-12-20 (not yet visible on git.kernel.org when this was written, so
the applied frequency is not known).

Build: trixie-rc3 tree + the series (`series.txt` item 13 and our GMAC0/PCIe DT patches rebased on it, commit 943f78a of branch t/213-dma-spi; not merged, so the release kernel is unchanged), `KREL_SUFFIX=-spi`, `config_sha256`
equal to trixie-rc3, 143 patches; installed side by side with rc3, software reboots. The flash was
**only read** (rule 2): no write, erase or partition change.

## Results

| Kernel / DT | Sample mode chosen by spi-sun6i | Result |
|---|---|---|
| rc3 (control, no series) | — | no DMA controller, no flash, no mtd (`A-rc3-control.txt`) |
| series, 40 MHz (as posted) | delay half-cycle (≤ 40 MHz) | flash found (`winbond w25q64dw`, JEDEC `ef6017`, 8 MiB, `mtd0`), DMA probed; **two full reads differ**; repeat: 4 reads with 64 KiB blocks differ from each other by 467-979 bytes, 2 reads with 32-byte blocks (no DMA: spi-sun6i uses DMA only above its 64-byte FIFO) by 29 bytes; the first 8 differences inspected each differ by one bit, the others were not inspected (`B-…`, `E-…`) |
| same kernel, DTB edited to 24 MHz | normal (≤ 24 MHz) | flash **not found**: `unrecognized JEDEC id bytes: ff 60 1f 80 00 00` (expected `ef 60 17`) (`D-…`) |
| same kernel, DTB edited to 8 MHz (BSP value) | normal | 6/6 full reads identical (md5 `478bcbb2a78bbeb6dbb522eecf13550d`), ~970 kB/s (`C-…`) |

Notes:
- `w25q64dw` is the spi-nor table name for JEDEC `ef6017`; the part on the board is marked
  W25Q64JW (same ID).
- Errors with 32-byte reads (PIO) show the problem is not only the DMA; it points at the SPI link
  timing, without proving it.
- The Radxa BSP device tree (board file `/usr/lib/linux-image-5.15.147-10-a733/allwinner/sun60i-a733-cubie-a7a.dtb`
  on the lab card, node `spi@2540000` and its `spidev@0` child, decompiled with dtc) uses 8 MHz for
  this flash (`spi-max-frequency = <0x7a1200>`, `clock-frequency = <0x7a1200>`) and pins PC2, PC3,
  PC4, PC12 with `allwinner,drive = <0x01>` (level 1 = 20 mA); the series uses the same pins with
  `drive-strength = <20>`. The nominal drive is the same (mainline maps `allwinner,drive = <1>` to
  20 mA); the drive register the BSP actually writes was not checked.
- The 8 MHz image md5 equals one of the 40 MHz reads (`small2`), consistent with 8 MHz being correct.
- Not tested: frequencies between 8 and 40 MHz other than 24, other boards, writes.

The DMA controller (1/3) and the SPI controllers (2/3) work: `sun6i-dma` probes and serves the SPI
transfers (130 virtual channels, matching the `dma-requests` remark of the review bot), and
`dtbs_check` on the A7A DTB has no warning from the new nodes.

## Next step

Report to the thread (draft 0009, needs the human's review and express authorization): the A7A
flash reads are not reliable at 40 MHz on our board; 8 MHz (vendor value) is. Before sending, check
the applied version in `sunxi/dt-for-7.6`.
