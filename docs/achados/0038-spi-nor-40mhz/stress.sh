#!/bin/sh
# Read-only stress: N full reads (64 KiB) and N (32 B) under the given governor; count reads whose md5
# differs from the reference image read at 8 MHz (478bcbb2...).
REF=478bcbb2a78bbeb6dbb522eecf13550d; N=${1:-20}; GOV=${2:-ondemand}
P=/sys/devices/system/cpu/cpufreq
for p in 0 6; do echo $GOV > $P/policy$p/scaling_governor; done
mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug 2>/dev/null
echo "gov=$GOV spi0 parent=$(cat /sys/kernel/debug/clk/spi0/clk_parent) rate=$(cat /sys/kernel/debug/clk/spi0/clk_rate) freq0=$(cat $P/policy0/scaling_cur_freq) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
for bs in 64k 32; do
  bad=0; i=0
  while [ $i -lt $N ]; do
    m=$(dd if=/dev/mtd0ro bs=$bs 2>/dev/null | md5sum | cut -d' ' -f1)
    [ "$m" = "$REF" ] || bad=$((bad + 1)); i=$((i + 1))
  done
  echo "bs=$bs gov=$GOV: $bad of $N reads differ from the 8 MHz reference"
done
for p in 0 6; do echo ondemand > $P/policy$p/scaling_governor; done
