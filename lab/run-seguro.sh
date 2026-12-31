#!/usr/bin/env bash
# Roda um teste de lab/testes/ no kernel SEGURO (BSP), pela serial, depois de religar a placa.
# Pela serial, um oops ou travamento fica gravado em serial.log mesmo se a rede cair.
# Copia também ~/.config/a733-lab/<teste>.conf, se existir (credenciais; nunca vai para o repo).
# Uso: [ENTRY=n] run-seguro.sh <teste> [timeout_s]   → logs/<data>-seguro-<teste>/
# ENTRY: entrada do menu onde o teste roda (padrão SAFE_ENTRY; 3 = "wifi", sem module_blacklist).
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
source "$LAB/vigia.sh"
t=${1:?uso: run-seguro.sh <teste> [timeout_s]}; TO=${2:-1200}
[ -f "$LAB/testes/$t.sh" ] || { echo "ERRO: falta lab/testes/$t.sh"; exit 1; }
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-seguro-$t"; mkdir -p "$OUT"; SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }
T="$BOARD_USER@$BOARD_HOST"
# o corte de energia não desmonta o cartão: grava o que estiver pendente antes (melhor esforço)
# shellcheck disable=SC2086
sync_placa() { ssh ${SSH_OPTS:-} -o ConnectTimeout=10 "$T" sync 2>/dev/null || true; }
echo "==> logs em $OUT"
check_board "$T" || exit 1
E=${ENTRY:-$SAFE_ENTRY}
# copia o teste (e as credenciais) ANTES de religar: a placa deve estar no seguro; no kernel de
# teste ela tem outro IP (TEST_BOARD_HOST) e o SSH pode nem existir.
# shellcheck disable=SC2086
ssh ${SSH_OPTS:-} "$T" "mkdir -p /root/a733-testes" && scp ${SSH_OPTS:-} "$LAB/testes/$t.sh" "$T:/root/a733-testes/" \
    || { echo "FALHA ao copiar o teste (placa no kernel seguro?)"; exit 1; }
CONF="$HOME/.config/a733-lab/$t.conf"
# shellcheck disable=SC2086
[ -f "$CONF" ] && scp ${SSH_OPTS:-} "$CONF" "$T:/root/a733-testes/$t.conf"
# shellcheck disable=SC2034  # VIGIA_HOST é lido por vigia.sh (source)
[ "$E" = "$SAFE_ENTRY" ] || VIGIA_HOST=${TEST_BOARD_HOST:-$BOARD_HOST}
echo "==> religando na entrada $E (estado limpo)"
sync_placa
if ! CON boot --entry "$E" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot.txt"; then
    echo "FALHA no boot da entrada $E"; cat "$OUT/boot.txt"
    [ "$E" = "$SAFE_ENTRY" ] && exit 3
    echo "==> devolvendo ao kernel seguro"
    CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt" && echo "    seguro OK" || echo "ATENÇÃO: placa não voltou ao seguro — needs-human"
    exit 3
fi
CON exec --log "$SER" --timeout 60 -- uname -a > "$OUT/uname.txt" 2>&1 || true
echo "==> teste $t (até ${TO}s)"
# iperf pelo Wi-Fi: a placa anuncia o servidor e a VM roda o cliente (o firewall só deixa a VM abrir)
# Several IPERF_SERVIDOR lines are allowed; a 4th field labels the round (wifi-perf.sh). Each run's
# JSON is kept (iperf-<label>-<dir>.json) so a stall inside a long run shows in the intervals.
( tail -n0 -F "$SER" 2>/dev/null | while read -r tag ip s lbl; do [ "$tag" = IPERF_SERVIDOR ] || continue  # sem grep: o do BusyBox não libera a saída por linha
    s=${s%$'\r'}; lbl=${lbl%$'\r'}; for dir in "" "-R"; do
        [ -n "$dir" ] && n=placa_tx || n=placa_rx
        j="$OUT/iperf-${lbl:-run}-$n.json"; sleep 2  # the one-client iperf3 server must finish the previous test
        timeout $((s + 20)) iperf3 -c "$ip" -t "$s" $dir --connect-timeout 5000 -J > "$j" 2>/dev/null
        r=$(awk -F':[ \t]*' '/"bits_per_second"/ {v=$2} END {gsub(/[ ,]/,"",v); printf "%d", v/1e6}' "$j")
        echo "METRIC wifi_iperf_$n${lbl:+_$lbl} ${r:-0} Mbit/s"
    done >> "$OUT/iperf-vm.txt"; done ) &
IPF=$!
vigiado "$SER" python3 "$LAB/console.py" exec --log "$SER" --timeout "$TO" -- \
    "dmesg -n 4; (while sleep 20; do echo BATIMENTO \$(cut -d' ' -f1 /proc/uptime); done) & B=\$!; IPERF_SERVER=$IPERF_SERVER IPERF_SECONDS=$IPERF_SECONDS sh /root/a733-testes/$t.sh; kill \$B" > "$OUT/teste-$t.txt" 2>&1
RC=$?
pkill -P $IPF 2>/dev/null; kill $IPF 2>/dev/null; [ -f "$OUT/iperf-vm.txt" ] && cat "$OUT/iperf-vm.txt" >> "$OUT/teste-$t.txt"
[ $RC -eq 99 ] && echo "RESULT placa_travou FAIL (vigia: sem serial e sem ping)" | tee -a "$OUT/teste-$t.txt"
grep -E '^(RESULT|METRIC|ETAPA) ' "$OUT/teste-$t.txt" || echo "    (sem linhas RESULT; rc=$RC — ver serial.log)"
# apaga as credenciais da placa (se ela ainda responder)
# shellcheck disable=SC2086
ssh ${SSH_OPTS:-} -o ConnectTimeout=10 "$T" "rm -f /root/a733-testes/$t.conf" 2>/dev/null || echo "AVISO: placa sem SSH depois do teste"
echo "==> religando no kernel seguro"
sync_placa
CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt" && echo "    seguro OK" || { echo "ATENÇÃO: placa não voltou ao seguro — needs-human"; exit 3; }
# shellcheck disable=SC2086
ssh ${SSH_OPTS:-} -o ConnectTimeout=20 "$T" "rm -f /root/a733-testes/$t.conf" 2>/dev/null || true
