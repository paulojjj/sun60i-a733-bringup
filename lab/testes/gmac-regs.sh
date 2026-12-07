#!/bin/sh
# Runs ON THE BOARD. Read-only dump (via /dev/mem) of the GMAC0 registers and the CCU clocks that feed
# it, to compare BSP vs mainline (issue #20, finding 0012: the soak freeze is mainline-only).
# Address sources: BSP DT (docs/achados/0004-bsp/21-dt-completo.dts, reg 0x4500000/0x8000 and
# 0x4508000/0x1000) and ccu-sun60i-a733.c in mainline (mbus 0x588, mbus gates 0x5e0-0x5ec,
# GMAC 0x1400-0x142c). Register names: stmmac dwmac4.h / dwmac4_dma.h.
# The MMC counters (0x700-0x8ff) are skipped because they may clear on read. Run it only with eth0 up
# (GMAC clocked and out of reset), otherwise reading the block can hang the bus.
K=$(uname -r)
echo "== uname"; echo "$K"
[ "$(cat /sys/class/net/eth0/operstate 2>/dev/null)" = up ] || { echo "eth0 not up"; echo "RESULT gmac_regs FAIL"; exit 1; }

if command -v python3 >/dev/null 2>&1; then
	faixa() {
		python3 -I - "$1" "$2" <<'EOF'
import mmap, os, sys
ini, fim = int(sys.argv[1], 0), int(sys.argv[2], 0)
pg = ini & ~0xfff
fd = os.open("/dev/mem", os.O_RDONLY | os.O_SYNC)
m = mmap.mmap(fd, ((fim - pg + 0xfff) & ~0xfff), mmap.MAP_SHARED, mmap.PROT_READ, offset=pg)
mv = memoryview(m).cast("I")
for a in range(ini, fim, 4):
    print("0x%08x=0x%08x" % (a, mv[(a - pg) // 4]))
EOF
	}
	echo "== reader: python3"
elif busybox devmem 0x02002588 >/dev/null 2>&1; then
	faixa() { a=$1; while [ "$a" -lt "$2" ]; do printf '0x%08x=%s\n' "$a" "$(busybox devmem "$a" 32)"; a=$((a + 4)); done; }
	echo "== reader: busybox devmem"
else
	echo "no python3 nor busybox devmem"; echo "RESULT gmac_regs FAIL"; exit 1
fi

G=0x04500000
echo "== CCU mbus (0x588) and mbus gates (0x5e0-0x5ec)"; faixa 0x02002588 0x0200258c; faixa 0x020025e0 0x020025f0
echo "== CCU GMAC (0x1400-0x142c)"; faixa 0x02003400 0x02003430
echo "== MAC 0x000-0x13c"; faixa $G $((G + 0x140))
echo "== MAC 0x0d0-0x0dc LPI is inside the range above; PHYIF 0x0f8; HW features 0x11c-0x128"
echo "== MTL 0xc00-0xd3c"; faixa $((G + 0xc00)) $((G + 0xd40))
echo "== DMA 0x1000-0x1018"; faixa $((G + 0x1000)) $((G + 0x101c))
echo "== DMA ch0 0x1100-0x116c"; faixa $((G + 0x1100)) $((G + 0x1170))
echo "== glue 0x4508000-0x450803c"; faixa 0x04508000 0x04508040
echo "== clk_summary (gmac/mbus/periph)"
grep -i -E "gmac|mbus|emac|ephy" /sys/kernel/debug/clk/clk_summary 2>/dev/null | head -30
echo "RESULT gmac_regs PASS"
