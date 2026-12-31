#!/bin/sh
# Read-only. 4 full reads (64 KiB blocks) + 2 (32-byte blocks, no DMA); md5, differing bytes and
# the distribution of flipped bits per differing byte over ALL differences.
cd /dev/shm || exit 1
f=$(od -An -tu4 --endian=big /sys/bus/spi/devices/spi0.0/of_node/spi-max-frequency 2>/dev/null | tr -d ' ')
echo "spi-max-frequency ${f:-?} kernel $(uname -r) boot $(cat /proc/sys/kernel/random/boot_id)"
dmesg | grep -E "spi-nor|spi0.0: setup"
mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug 2>/dev/null
echo "spi0 clk: parent=$(cat /sys/kernel/debug/clk/spi0/clk_parent 2>/dev/null) rate=$(cat /sys/kernel/debug/clk/spi0/clk_rate 2>/dev/null)"
echo "cpu: $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq) $(cat /sys/devices/system/cpu/cpufreq/policy6/scaling_cur_freq) temp $(cat /sys/class/thermal/thermal_zone0/temp)"
[ -e /dev/mtd0ro ] || { echo "NO_MTD"; exit 0; }
cat /sys/bus/spi/devices/spi0.0/spi-nor/jedec_id
for i in 1 2 3 4; do dd if=/dev/mtd0ro of=big$i bs=64k 2>/dev/null; done
for i in 1 2; do dd if=/dev/mtd0ro of=small$i bs=32 2>/dev/null; done
md5sum big? small?
for p in "big1 big2" "big1 big3" "big1 big4" "small1 small2" "big1 small1"; do
  set -- $p
  cmp -l $1 $2 | awk -v n="$1 vs $2" '
    function bits(x,  c){c=0; while(x){c+=x%2; x=int(x/2)}; return c}
    function oct(s,  v,i){v=0; for(i=1;i<=length(s);i++) v=v*8+substr(s,i,1); return v}
    {a=oct($2); b=oct($3); x=0; for(k=0;k<8;k++){ if(int(a/2^k)%2 != int(b/2^k)%2) x++ }; h[x]++; t++}
    END{printf "%s: %d bytes differ; bits per byte:", n, t; for(k=1;k<=8;k++) if(h[k]) printf " %d:%d", k, h[k]; print ""}'
done
t0=$(cut -d' ' -f1 /proc/uptime); dd if=/dev/mtd0ro of=/dev/null bs=64k 2>/dev/null; t1=$(cut -d' ' -f1 /proc/uptime)
echo "$t0 $t1" | awk '{printf "read speed %d kB/s\n", 8192/($2-$1)}'
rm -f big? small?
