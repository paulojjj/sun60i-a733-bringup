#!/bin/sh
# Roda NA PLACA. Lê (só leitura, via /dev/mem) os registradores ligados ao USB2/DWC3 do A733 para
# comparar BSP × mainline (issue #21, achado 0008). Fontes dos endereços: DT do BSP
# (docs/achados/0004-bsp/21-dt-completo.dts) e ccu-sun60i-a733.c / sun55i-pck600.c do mainline.
# DWC3 e u2phy só são lidos no BSP (driver ligado): no mainline o DWC3 falha, desliga clocks e
# reafirma o reset, e ler um bloco sem clock pode travar o barramento.
K=$(uname -r)
echo "== uname"; echo "$K"

if busybox devmem 0x07060008 >/dev/null 2>&1; then
	rd() { printf '0x%08x=%s\n' "$1" "$(busybox devmem "$1" 32)"; }
	faixa() { a=$1; while [ "$a" -lt "$2" ]; do rd "$a"; a=$((a + 4)); done; }
	echo "== leitor: busybox devmem"
elif command -v python3 >/dev/null 2>&1; then
	faixa() {
		python3 -I - "$1" "$2" <<'EOF'
import mmap, os, struct, sys
ini, fim = int(sys.argv[1]), int(sys.argv[2])
pg = ini & ~0xfff
fd = os.open("/dev/mem", os.O_RDONLY | os.O_SYNC)
m = mmap.mmap(fd, ((fim - pg + 0xfff) & ~0xfff), mmap.MAP_SHARED, mmap.PROT_READ, offset=pg)
mv = memoryview(m).cast("I")
for a in range(ini, fim, 4):
    print("0x%08x=0x%08x" % (a, mv[(a - pg) // 4]))
EOF
	}
	rd() { faixa "$1" $(($1 + 4)); }
	echo "== leitor: python3"
else
	echo "sem busybox devmem nem python3"; echo "RESULT usb_regs FAIL"; exit 1
fi

echo "== PCK-600: PWPR(+0) e PWSR(+8) por domínio (0=VI ... 7=PCIE 8=USB2 ...)"
i=0
while [ $i -le 10 ]; do
	b=$((0x07060000 + i * 0x1000)); echo "-- dominio $i"; rd $b; rd $((b + 8)); i=$((i + 1))
done
echo "== PCK-600 USB2: atrasos (0x170 0x174 0xc00 0xc04 0xc10)"
for o in 0x170 0x174 0xc00 0xc04 0xc10; do rd $((0x07068000 + o)); done

echo "== CCU 0x2002000: gates de barramento 0x500-0x600 (msi-lite em 0x594/0x59c/0x5a4)"
faixa $((0x02002500)) $((0x02002600))
echo "== CCU USB/PCIe/SerDes 0x1300-0x13d0"
faixa $((0x02003300)) $((0x020033d0))
echo "== CCU 0x1b00-0x1b40 (usb2-sys em 0x1b30)"
faixa $((0x02003b00)) $((0x02003b40))

echo "== SYS_CFG 0x3000000-0x3000100 e 0x3000300-0x3000320 (res_base do u2phy no BSP)"
faixa $((0x03000000)) $((0x03000100))
faixa $((0x03000300)) $((0x03000320))

echo "== R-PIO 0x7025080-0x7025180: banco PL (+0x80) e PM (+0x100); mux em +0x0 (4 bits/pino: 0=entrada 1=saída), dados em +0x10, pull em +0x30"
faixa $((0x07025080)) $((0x07025180))

case "$K" in
*a733bringup*)
	echo "== mainline: DWC3/u2phy não lidos (bloco sem clock após a falha)";;
*)
	echo "== DWC3 globais 0x6a0c100-0x6a0c1b0 (GSNPSID em 0xc120, VER_NUMBER em 0xc1a0)"
	faixa $((0x06a0c100)) $((0x06a0c1b0))
	echo "== SerDes subsys 0x6c00000-0x6c00010 e DBG_CTL 0x6c000f0 (USB3P1_BGR em +0x8; fonte: BSP sunxi-cadence-combophy.c)"
	faixa $((0x06c00000)) $((0x06c00010))
	rd $((0x06c000f0))
	echo "== u2phy 0x6b00000-0x6b00040"
	faixa $((0x06b00000)) $((0x06b00040));;
esac
echo "RESULT usb_regs PASS"
