#!/bin/sh
# Roda NA PLACA (via lab/run-sem-tx.sh ou run-seguro.sh). memtester COM o rádio fazendo scans.
# Achado 0008: as corrupções são bits que caem de 1 para 0 com o rádio operando. Se o memtester
# achar bits trocados só com o rádio ativo (comparar com testes/memtester.sh na mesma entrada),
# o problema é de hardware (DRAM/alimentação/interferência), não do driver.
# Usa wifi-bsp.sh (já na placa, em /root/a733-testes) em modo scan, sem credenciais.
# Opcional em wifi-memtester.conf: MEMT_MB (total, padrão disponível - 700), MEMT_PROCS (4), MEMT_LOOPS (3),
# WIFI_MODO (scan|up), WIFI_SCAN_ARGS (ex.: passive), WIFI_SCAN_PAUSA (s), WIFI_TXPOWER (mBm).
D=/root/a733-testes; [ -f $D/wifi-memtester.conf ] && . $D/wifi-memtester.conf
[ -f $D/wifi-bsp.sh ] || { echo "RESULT wifi_memtester FAIL falta $D/wifi-bsp.sh"; exit 0; }
rm -f $D/wifi-bsp.conf   # modo scan não precisa de senha
uname -r; free -m | sed -n 2p
for r in /sys/class/regulator/regulator.*; do [ "$(cat $r/name 2>/dev/null)" = vcc09-lpddr5 ] && echo "eldo1 vcc09-lpddr5: $(cat $r/microvolts) uV"; done
WIFI_SEM_NM=${WIFI_SEM_NM:-0} WIFI_MODO=${WIFI_MODO:-scan} WIFI_SCAN_ARGS=${WIFI_SCAN_ARGS:-} WIFI_SCAN_PAUSA=${WIFI_SCAN_PAUSA:-10} WIFI_TXPOWER=${WIFI_TXPOWER:-} WIFI_SOAK=${WIFI_SOAK:-900} sh $D/wifi-bsp.sh > /tmp/wifi.$$ 2>&1 &
W=$!
for i in $(seq 1 90); do grep -q 'ETAPA 4' /tmp/wifi.$$ && break; grep -q 'RESULT .*FAIL' /tmp/wifi.$$ && break; sleep 1; done
grep -E '^(ETAPA|RESULT)' /tmp/wifi.$$
grep -q 'ETAPA 4' /tmp/wifi.$$ || { echo "RESULT wifi_memtester FAIL rádio não chegou aos scans"; exit 0; }
N=${MEMT_PROCS:-4}; L=${MEMT_LOOPS:-3}
MB=${MEMT_MB:-$(( $(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo) - 700 ))}; MB=$((MB / N))
export MEMTESTER_TEST_MASK=0x180FF   # testes que RODAM: os rápidos (0–7, 15, 16)
echo "ETAPA 5 memtester com rádio (${WIFI_MODO:-scan} ${WIFI_SCAN_ARGS:-} tx=${WIFI_TXPOWER:-padrão}): ${N} x ${MB}M x$L ($(cut -d' ' -f1 /proc/uptime) s)"
i=0; while [ $i -lt $N ]; do
    ( memtester "${MB}M" "$L" 2>&1; echo "RC $?" ) | stdbuf -o0 tr "\b\r" "\n\n" \
        | grep -a --line-buffered -E "FAILURE|^Loop|^RC |could not" | sed -u "s/^/MT$i /" | tee /tmp/memt.$$.$i &
    i=$((i + 1))
done
while [ "$(cat /tmp/memt.$$.* 2>/dev/null | grep -c ' RC ')" -lt $N ]; do
    sleep 10; kill -0 $W 2>/dev/null || { echo "AVISO: o teste do rádio terminou antes do memtester"; break; }
done
kill $W 2>/dev/null
echo "ETAPA 6 fim ($(cut -d' ' -f1 /proc/uptime) s)"
grep -E '^(ETAPA|RESULT)' /tmp/wifi.$$ | tail -3
grep -i -E 'txpower|NetworkManager parado' /tmp/wifi.$$ | head -4
echo "scans ok: $(grep SCANS_OK /tmp/wifi.$$ | tail -1 | cut -d' ' -f2)"
F=$(cat /tmp/memt.$$.* | grep -c FAILURE)
echo "falhas do memtester: $F"
[ "$F" -eq 0 ] && echo "RESULT wifi_memtester PASS ${N}x${MB}M x$L" || echo "RESULT wifi_memtester FAIL falhas=$F"
