#!/bin/sh
# Read-only: 4 full reads with 64k blocks, 2 with 32-byte blocks, md5 and differing byte counts.
cd /dev/shm || exit 1
f=$(od -An -tu4 --endian=big /sys/bus/spi/devices/spi0.0/of_node/spi-max-frequency | tr -d ' ')
echo "spi-max-frequency $f kernel $(uname -r)"
for i in 1 2 3 4; do dd if=/dev/mtd0ro of=big$i bs=64k 2>/dev/null; done
for i in 1 2; do dd if=/dev/mtd0ro of=small$i bs=32 2>/dev/null; done
md5sum big? small?
for p in "big1 big2" "big1 big3" "big1 big4" "small1 small2" "big1 small1"; do set -- $p; echo "$1 vs $2: $(cmp -l $1 $2 | wc -l) bytes differ"; done
t0=$(cut -d' ' -f1 /proc/uptime); dd if=/dev/mtd0ro of=/dev/null bs=64k 2>/dev/null; t1=$(cut -d' ' -f1 /proc/uptime)
echo "$t0 $t1" | awk '{printf "read speed %d kB/s\n", 8192/($2-$1)}'
rm -f big? small?
