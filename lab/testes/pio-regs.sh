#!/bin/sh
# Roda NA PLACA. SÓ LEITURA (/dev/mem): registradores do R-PIO (bancos PL e PM) para saber o estado
# real de pinos que o kernel não reserva (achado 0009: VBUS PL2/PM5).
# Layout NCAT2 do driver mainline (pinctrl-sunxi.h: D1_BANK_MEM_SIZE 0x30, mux +0x0 com 4 bits
# por pino, dados +0x10, pull +0x24; pinctrl-sun55i-a523-r.c usa NCAT2 para sun60i-a733-r-pinctrl).
# Base 0x07025000 (nó pinctrl@7025000 do DT). O R-PIO tem clock nos dois kernels (driver ligado).
echo "== uname"; uname -r
python3 -I - <<'PY'
import mmap, os
base = 0x07025000
fd = os.open("/dev/mem", os.O_RDONLY | os.O_SYNC)
m = mmap.mmap(fd, 0x1000, mmap.MAP_SHARED, mmap.PROT_READ, offset=base)
mv = memoryview(m).cast("I")
for a in range(0, 0x60, 4):
    print("0x%08x=0x%08x" % (base + a, mv[a // 4]))
def pino(nome, banco, n):
    b = banco * 0x30
    mux = (mv[(b + (n // 8) * 4) // 4] >> ((n % 8) * 4)) & 0xf
    dado = (mv[(b + 0x10) // 4] >> n) & 1
    pull = (mv[(b + 0x24 + (n // 16) * 4) // 4] >> ((n % 16) * 2)) & 3
    print("PINO %s mux=%d dado=%d pull=%d" % (nome, mux, dado, pull))
for nome, banco, n in (("PL2", 0, 2), ("PM5", 1, 5), ("PM0", 1, 0), ("PM1", 1, 1), ("PL0", 0, 0)):
    pino(nome, banco, n)
PY
echo "RESULT pio_regs PASS"
