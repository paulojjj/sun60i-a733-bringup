# 0041: A733 pad voltage fix (0xaaaaaaaa): SPI-NOR failures of finding 0038 are gone (#224, #223)

Date: 2026-12-23. Patch under test: Chen-Yu Tsai, "pinctrl: sunxi: Fix automatic voltage detection
value on A733" (`<20261221131357.2904549-1-wens@kernel.org>`, 2026-12-21). It fixes 04b93ac5f082, in
v7.4: that commit writes 0x55555555 to GPIO_POW_MOD_SEL, which per the patch description forces
3.3 V mode on every bank; automatic detection is 0xaaaaaaaa. trixie-rc4 has the v7.4 code.
On the Cubie A7A the SPI-NOR is on bank PC, supplied at 1.8 V.

## Setup
Two kernels from the same tree (main eaf75f8 + Jerome Brunet's DMA/SPI series, commit 943f78a),
same config and identical DTBs; the only difference in the patch list is the fix:
- **A** `7.4.0-a733bringup-pva+`: without the fix.
- **B** `7.4.0-a733bringup-pvb+`: with the fix.

Boots alternate A/B by software reboot, entry picked on the serial menu, no power cycle. For each
frequency only `spi-max-frequency` changes in the installed DTB. Each boot reads the flash 6 times
(4 with large blocks, 2 with small blocks). The flash was **only read**. No regulator was changed.
Scripts: `0041-pinctrl-auto-voltage/ab.sh`, `reads2.sh`; output: `ab-1.log`, `ab-2.log`.

## Result
| Frequency | A, without the fix | B, with the fix |
|---|---|---|
| 24 MHz (parent sys-24M) | **10/10 boots: flash not found**, `unrecognized JEDEC id bytes: ff f0 1f 80 00 00` | 10/10 boots: JEDEC `ef6017`, 60/60 reads equal `478bcbb2a78bbeb6dbb522eecf13550d` |
| 40 MHz (parent pll-periph0-200M) | **2/2 boots with read errors**: up to 94354 bytes differ between two full reads, mostly single-bit; 1 of 12 reads equals `478bcbb2...` | 2/2 boots: 12/12 reads equal `478bcbb2...` |

`478bcbb2...` is the image read consistently in finding 0038. It was not checked against an
independent reader.

This corrects finding 0038, which had no cause for the errors: the wrong pad mode explains the
24 MHz failure and is the likely cause of the 40 MHz errors. At 40 MHz the sample is small, and
kernels without the fix also had clean boots in finding 0038.

## Other functions on kernel B
`lab/run.sh --profile trixie` (one boot, Ethernet throughput aside, see below): boot, link, wifi-link, wifi-bsp, usb-vbus (4 disks, one
SuperSpeed) and bt pass. SD: the root runs from it; 512 MiB of files read after dropping caches, 0 mmc
errors in dmesg.

Ethernet: link 1000/full. Three runs of 20 s each way with the VM idle: TX 939, 939, 938 / RX 939, 939,
939 Mbit/s, 0 interface errors (`sd-eth.txt`). The battery's own throughput checks failed (TX 806, RX
634, floor 900), measured while a 12-job kernel build loaded the VM, which is the iperf3 server; the
idle-VM runs on the same boot do not show it.

## Not tested
The POW_MOD_SEL register was not read back. No eMMC module is fitted. No writes to the flash. One board.

## Side finding: 90 s shutdown
One reboot took 90 s longer: `serial-getty@ttyS0` (login + bash on the serial console) did not stop on
SIGTERM and systemd killed it at its default limit. It is the only occurrence in the journal; why that
shell did not exit is not known. The board now has a drop-in with `TimeoutStopSec=5` for that unit.
