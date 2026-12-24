# 0038: Cubie A7A SPI-NOR with the DMA/SPI series: intermittent read errors, no reproducible cause (#213)

> Update 2026-12-23: the likely cause is the wrong A733 pad voltage mode in v7.4, see finding 0041.

Date: 2026-12-20. Series under test: Jerome Brunet, "arm64: dts: allwinner: a733: Add DMA and SPI
support" v1 (`<20261217-a733-dma-spi-v1-0-6c4db198b44e@baylibre.com>`), 3/3 enables the SPI-NOR of
the Cubie A7A at `spi-max-frequency = <40000000>`. Chen-Yu Tsai applied it "with some tweaks" to
`sunxi/dt-for-7.6` on 2026-12-20 (not yet visible on git.kernel.org when this was written, so
the applied frequency is not known).

Build: trixie-rc3 tree + the series (`series.txt` item 13 and our GMAC0/PCIe DT patches rebased on
it, commit 943f78a of branch t/213-dma-spi; not merged, so the release kernel is unchanged),
`KREL_SUFFIX=-spi`, `config_sha256` equal to trixie-rc3, 143 patches; installed side by side with
rc3, software reboots with the entry picked on the serial menu. Other frequencies: same kernel, only
`spi-max-frequency` of `flash@0` changed in the installed DTB (fdtput). The flash was **only read**
(rule 2): no write, erase or partition change.

**Summary.** The first boot at 40 MHz gave many read errors; three later boots at 40 MHz (78 full
reads: 6 + 6 + 66, with Wi-Fi traffic and with the CPU at its top frequency) gave none. 24 MHz fails the JEDEC
ID read in 2 of 2 boots. One isolated error at 20 MHz. The trigger of the 40 MHz errors is not
known, so the first-boot result alone does not show that 40 MHz is unreliable on this board.

## Results (one line per boot)

| Boot | Frequency, spi0 clock parent | Result |
|---|---|---|
| control | rc3, no series | no DMA controller, no flash, no mtd (`A-rc3-control.txt`) |
| 1 (2026-12-20 16:20) | 40 MHz, parent not recorded | flash found (`winbond w25q64dw`, JEDEC `ef6017`, 8 MiB); **reads differ**: 4 reads with 64 KiB blocks differ by 467-979 bytes, 2 with 32-byte blocks by 29 bytes; the first 8 differences inspected are single-bit flips, the rest were not inspected (`B-…`, `E-…`) |
| 2 | 24 MHz | **flash not found**: `unrecognized JEDEC id bytes: ff 60 1f 80 00 00` (`D-…`) |
| 3 | 8 MHz | 6/6 reads identical, md5 `478bcbb2a78bbeb6dbb522eecf13550d` (`C-…`) |
| 4-13 (sweep, `F-…`) | 40 (parent not recorded: the capture was added after this boot), 32 (480M), 30 (300M), 25 (300M), 20 (300M), 16 (480M), 12 (sys-24M), 8 (sys-24M), 40 (200M), 8 (sys-24M) | all 6 reads identical and equal to `478bcbb2…` in every boot, **except 20 MHz**: one 32-byte-block read differed in 44 bytes (bits flipped per byte: 1 in 9, 2 in 24, 3 in 10, 4 in 1) |
| 14 (`G-…`) | 24 MHz, parent sys-24M (undivided) | **flash not found**, same ID bytes as boot 2 |
| 15 (`G-…`, `H-…`) | 40 MHz, pll-periph0-200M | 6/6 identical; stress 10+10 reads under `ondemand` and 10+10 under `performance`: 0 differ from `478bcbb2…`; again 10+10 while a Wi-Fi iperf run was active (iperf started about 8 s before the reads, 150 s each direction, RX 171 / TX 234 Mbit/s; overlap shown by timestamps only): 0 differ |

Read speeds (64 KiB blocks): 40 MHz ~4.7 MB/s, 32 ~3.9, 30 ~3.6, 25 ~3.0, 20 ~2.4, 16 ~1.9,
12 ~1.5, 8 ~0.97.

Notes:
- `w25q64dw` is the spi-nor table name for JEDEC `ef6017` (`drivers/mtd/spi-nor/winbond.c`, which
  lists W25Q64JW); the part on the board is marked W25Q64JW.
- spi-sun6i (A523/R329 config, `has_clk_ctl` false) picks the sample mode from the clock: normal up
  to 24 MHz, half-cycle delay above 24 and up to 40 MHz. 32-byte reads do not use DMA (the driver
  uses DMA only for transfers longer than its 64-byte FIFO).
- The 24 MHz failure is the only reproducible one (2/2); its clock is the 24 MHz oscillator
  undivided, in normal sample mode. 12 and 8 MHz from the same oscillator (divided) work.
- The image `478bcbb2…` was read identically at 8 to 40 MHz in many boots; it is very likely the
  flash content, but it was not checked against an independent reader (e.g. the vendor kernel).
- The Radxa BSP device tree (`/usr/lib/linux-image-5.15.147-10-a733/allwinner/sun60i-a733-cubie-a7a.dtb`
  on the lab card, node `spi@2540000` and its `spidev@0` child) uses 8 MHz for this flash and
  `allwinner,drive = <0x01>` (20 mA in mainline's reading) on PC2, PC3, PC4, PC12; the series uses the
  same pins with `drive-strength = <20>`. The BSP drive register was not checked.
- Hypotheses tested and not supported: CPU frequency changes (same result with `performance`), Wi-Fi
  traffic next to the flash (timing consistent with overlap). Not tested: a clean base (sunxi/for-next + the series only, without our
  patch queue), other boards, writes, what differed in boot 1 (its clock parent was not recorded).

The DMA controller (1/3) and the SPI controllers (2/3) work: `sun6i-dma` probes and serves the SPI
transfers (130 virtual channels, matching the `dma-requests` remark of the review bot), and
`dtbs_check` on the A7A DTB has no warning from the new nodes.

## Next step

Nothing to report upstream: the 40 MHz errors are not reproducible and the only reproducible failure
(24 MHz) is not a value the series uses. Draft 0009 is withdrawn. If a later kernel with this series
shows read errors again, record the spi0 clock parent and the board state at that moment.
