#!/bin/sh
# Runs ON THE BOARD (issue #20, finding 0012). Read-modify-write of one 32-bit GMAC/CCU register via
# /dev/mem, to try BSP register values on mainline without rebuilding. Only use with eth0 up.
# Usage: gmac-poke.sh <addr> <clear_mask> <set_mask>   (prints old and new value)
python3 -I - "$1" "${2:-0}" "${3:-0}" <<'PY'
import mmap, os, sys
a, clr, st = (int(x, 0) for x in sys.argv[1:4])
# Only GMAC0 (0x4500000-0x4508fff, BSP DT reg) and the CCU GMAC/MBUS registers that gmac-regs.sh
# reads (0x2002588-0x20025ef, 0x2003400-0x200342f): never an arbitrary /dev/mem write.
ok = 0x4500000 <= a < 0x4509000 or 0x2002588 <= a < 0x20025f0 or 0x2003400 <= a < 0x2003430
if not ok or a % 4:
    sys.exit("refused: 0x%x is not an aligned GMAC0/CCU-GMAC register" % a)
pg = a & ~0xfff
fd = os.open("/dev/mem", os.O_RDWR | os.O_SYNC)
m = mmap.mmap(fd, 0x1000, mmap.MAP_SHARED, mmap.PROT_READ | mmap.PROT_WRITE, offset=pg)
mv = memoryview(m).cast("I")
o = mv[(a - pg) // 4]
if clr or st:
    mv[(a - pg) // 4] = (o & ~clr) | st
print("0x%08x: 0x%08x -> 0x%08x" % (a, o, mv[(a - pg) // 4]))
PY
