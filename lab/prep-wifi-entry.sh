#!/bin/bash
# Roda NA PLACA (root). Acrescenta ao extlinux.conf a entrada 3 "wifi": cópia da "seguro" sem o
# module_blacklist do AIC8800 (issue #21). As entradas 1 e 2 e o default não mudam. Idempotente.
# Uso (da VM): scp lab/prep-wifi-entry.sh root@PLACA: && ssh root@PLACA bash prep-wifi-entry.sh
set -euo pipefail
C=/boot/extlinux/extlinux.conf
grep -q '^label wifi' $C && { echo "entrada wifi já existe"; exit 0; }
cp -n $C $C.antes-wifi
awk '/^label seguro/{f=1; next} /^label /{f=0} f' $C > /tmp/seguro.$$
[ -s /tmp/seguro.$$ ] || { echo "ERRO: entrada seguro não encontrada"; exit 1; }
{ echo; echo "label wifi"
  sed -e 's/menu label seguro:/menu label wifi (AIC8800 liberado):/' \
      -e 's/ module_blacklist=[^ ]*//' -e '/^[[:space:]]*$/d' /tmp/seguro.$$; } >> $C
rm -f /tmp/seguro.$$
sync; grep -A6 "^label wifi" $C
