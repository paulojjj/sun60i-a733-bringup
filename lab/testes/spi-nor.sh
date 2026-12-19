#!/bin/sh
# Runs ON THE BOARD (trixie). SPI-NOR flash and DMA controller (#213), from Jerome Brunet's series
# "arm64: dts: allwinner: a733: Add DMA and SPI support" v1. READ-ONLY: the flash is never written,
# erased or repartitioned (rule 2: SPI flash writes are a human gate).
# 1) the A733 DMA controller probed (sun6i-dma at 0x04601000) and registered channels;
# 2) spi-nor found a flash on spi0 and reports its part and JEDEC ID (sysfs spi-nor/) (Cubie A7A: Winbond W25Q64JW, 8 MiB);
# 3) /proc/mtd has it, at the expected size;
# 4) the whole flash is read twice through the read-only mtd node and both md5 sums match (stable
#    reads), with the read speed of the second pass;
# 5) no new spi/dma/mtd errors in dmesg.
# Control (A/B): a kernel without the series has no flash node, so steps 2-4 must fail there.
r() { echo "RESULT $1 $2 ${3:-}"; }
D0=$(dmesg | wc -l)

dmesg | grep -iE "sun6i-dma|4601000\.dma|spi-nor|spi0|w25q|mtd" | tail -n 20
if ls -d /sys/bus/platform/drivers/sun6i-dma/*4601000* >/dev/null 2>&1; then
    n=$(ls /sys/class/dma 2>/dev/null | wc -l)
    r dma_probe PASS "sun6i-dma bound, $n channels in /sys/class/dma"
else
    r dma_probe FAIL "no sun6i-dma device at 0x04601000"
fi

n=""; for d in /sys/bus/spi/devices/spi*/spi-nor; do [ -d "$d" ] && n=$d && break; done
if [ -n "$n" ]; then
    pn=$(cat "$n/partname" 2>/dev/null); mf=$(cat "$n/manufacturer" 2>/dev/null)
    id=$(cat "$n/jedec_id" 2>/dev/null)
    echo "spi-nor: $n manufacturer=$mf partname=$pn jedec_id=$id"
    case $pn in w25q64*) r spinor_probe PASS "$mf $pn, JEDEC $id" ;;
                *) r spinor_probe FAIL "unexpected part: $mf $pn, JEDEC $id" ;; esac
else
    r spinor_probe FAIL "no spi-nor device in /sys/bus/spi/devices"
fi

cat /proc/mtd
line=$(grep -m1 -E '^mtd[0-9]+:' /proc/mtd)
dev=${line%%:*}
size=$(echo "$line" | awk '{print $2}')
if [ -n "$dev" ] && [ "$((0x$size))" -eq 8388608 ]; then
    r mtd_size PASS "$dev 8 MiB"
else
    r mtd_size FAIL "${line:-no mtd device}"
fi

if [ -n "$dev" ] && [ -e "/dev/${dev}ro" ]; then
    a=$(dd if="/dev/${dev}ro" bs=64k 2>/dev/null | md5sum | cut -d' ' -f1)
    t0=$(cut -d' ' -f1 /proc/uptime)
    b=$(dd if="/dev/${dev}ro" bs=64k 2>/dev/null | md5sum | cut -d' ' -f1)
    t1=$(cut -d' ' -f1 /proc/uptime)
    kbs=$(echo "$t0 $t1" | awk '{d = $2 - $1; if (d <= 0) d = 0.01; printf "%d", 8192 / d}')
    echo "METRIC spinor_read_kBps $kbs"
    blank=$(dd if="/dev/${dev}ro" bs=64k 2>/dev/null | tr -d '\377' | wc -c)
    echo "flash md5 $a / $b; bytes other than 0xff: $blank"
    [ -n "$a" ] && [ "$a" = "$b" ] && r spinor_read PASS "2 full reads, md5 $a, $kbs kB/s" || r spinor_read FAIL "md5 $a vs $b"
else
    r spinor_read FAIL "no /dev/${dev:-mtdN}ro"
fi

NEW=$(dmesg | tail -n +"$((D0 + 1))" | grep -iE "spi|dma|mtd|oops|bug")
[ -z "$NEW" ] && r spinor_dmesg PASS || { echo "$NEW"; r spinor_dmesg FAIL; }
