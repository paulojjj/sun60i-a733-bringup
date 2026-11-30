#!/bin/bash
# Roda NA PLACA (root). Acrescenta ao extlinux.conf a entrada <rótulo>: cópia da <base> com outro DTB
# (linha fdt) e, opcionalmente, parâmetros extras no append. Idempotente.
# Uso (da VM): scp lab/prep-fdt-entry.sh root@PLACA: && ssh root@PLACA bash prep-fdt-entry.sh <rótulo> <base> <dtb> [extras]
set -euo pipefail
C=/boot/extlinux/extlinux.conf
L=${1:?rótulo}; B=${2:?base}; F=${3:?dtb}; X=${4:-}
[ -f "$F" ] || { echo "ERRO: falta $F"; exit 1; }
grep -q "^label $L\$" $C && { echo "entrada $L já existe"; exit 0; }
cp -n $C $C.antes-$L
awk -v b="$B" '$0 == "label " b {f=1; next} /^label /{f=0} f' $C > /tmp/base.$$
[ -s /tmp/base.$$ ] || { echo "ERRO: entrada $B não encontrada"; exit 1; }
{ echo; echo "label $L"
  sed -e "s|menu label \([^:]*\):|menu label \1 [$L]:|" -e "s|^\([[:space:]]*\)fdt .*|\1fdt $F|" \
      -e "/^[[:space:]]*append/s|\$|${X:+ $X}|" -e '/^[[:space:]]*$/d' /tmp/base.$$; } >> $C
rm -f /tmp/base.$$
sync; grep -n "^label" $C; grep -A6 "^label $L\$" $C
