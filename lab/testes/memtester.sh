#!/bin/sh
# Roda NA PLACA via lab/run-seguro.sh memtester. Testa a DRAM com o memtester (userspace), sem Wi-Fi.
# Achado 0008: a corrupção com o aic8800 só aparece com >2 GB de RAM; isto separa DRAM ruim de
# software. Opcional em ~/.config/a733-lab/memtester.conf: MEMT_MB (padrão: disponível - 512 MB),
# MEMT_LOOPS (padrão 3), MEMT_MASK (testes que RODAM; padrão 0x180FF = 0–7, 15, 16; os lentos 8–14 ficam de fora), MEMT_PROCS (padrão nproc; o total é dividido entre eles).
D=/root/a733-testes; [ -f $D/memtester.conf ] && . $D/memtester.conf
uname -r; free -m | head -2
MB=${MEMT_MB:-$(( $(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo) - 512 ))}
L=${MEMT_LOOPS:-3}; N=${MEMT_PROCS:-$(nproc)}; MB=$((MB / N))
export MEMTESTER_TEST_MASK=${MEMT_MASK:-0x180FF}
echo "ETAPA 1 memtester mask=$MEMTESTER_TEST_MASK ${N} processos x ${MB}M x$L ($(cut -d' ' -f1 /proc/uptime) s)"
i=0; P=""; while [ $i -lt $N ]; do ( memtester "${MB}M" "$L" 2>&1; echo "RC $?" ) | stdbuf -o0 tr "\b\r" "\n\n" | grep -a --line-buffered -E "FAILURE|^Loop|^RC |got|could not" | sed -u "s/^/MT$i /" | tee /tmp/memt.$$.$i & P="$P $!"; i=$((i + 1)); done
wait
rc=0; for f in /tmp/memt.$$.*; do r=$(awk '/ RC /{print $3}' $f); [ "${r:-1}" = 0 ] || rc=1; done
grep -c FAILURE /tmp/memt.$$.* 
echo "ETAPA 2 fim ($(cut -d' ' -f1 /proc/uptime) s)"
dmesg | grep -i -E 'Oops|BUG:|Unable to handle|EDAC|ecc' | head -5
[ $rc -eq 0 ] && echo "RESULT memtester PASS ${MB}M x$L" || echo "RESULT memtester FAIL rc=$rc ${MB}M x$L"
