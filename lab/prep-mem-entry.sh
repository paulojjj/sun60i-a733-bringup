#!/bin/bash
# Roda NA PLACA (root). Acrescenta ao extlinux.conf a entrada "<base>-mem<N>": cópia da <base> ("teste" por padrão) com
# mem=<N> no append. A RAM começa em 0x40000000: mem=3G fica abaixo de 4 GB (bit 32) e mem=1G
# abaixo de 0x80000000 (bit 31).
# Serve para separar corrupção por DMA acima de 4 GB de bug no driver (achado 0008, issue #21).
# As entradas existentes e o default não mudam. Idempotente.
# Uso (da VM): scp lab/prep-mem-entry.sh root@PLACA: && ssh root@PLACA bash prep-mem-entry.sh [3G|1G|chave=valor] [entrada-base, padrão teste]
set -euo pipefail
C=/boot/extlinux/extlinux.conf
M=${1:-3G}; B=${2:-teste}
# "3G" vira mem=3G (rótulo <base>-mem3g); "chave=valor" entra como está (rótulo <base>-<chave sem _>)
case $M in *=*) P=$M; L=$B-$(echo "${M%%=*}" | tr -d '_' | tr 'A-Z' 'a-z');; *) P=mem=$M; L=$B-mem${M,,};; esac
grep -q "^label $L\$" $C && { echo "entrada $L já existe"; exit 0; }
cp -n $C $C.antes-$L
awk -v b="$B" '$0 == "label " b {f=1; next} /^label /{f=0} f' $C > /tmp/teste.$$
[ -s /tmp/teste.$$ ] || { echo "ERRO: entrada $B não encontrada"; exit 1; }
{ echo; echo "label $L"
  sed -e "s/menu label \([^:]*\):/menu label \1 $P:/" \
      -e "/^[[:space:]]*append/s/\$/ $P/" -e '/^[[:space:]]*$/d' /tmp/teste.$$; } >> $C
rm -f /tmp/teste.$$
sync; grep -n "^label" $C; grep -A6 "^label $L\$" $C
