#!/usr/bin/env bash
# Roda um teste de lab/testes/ SEM o adaptador serial (issue #21: separar o efeito do adaptador
# TTL). A entrada é escolhida trocando o "default" do extlinux (só no cartão de teste); a placa é
# religada pela tomada e o teste roda por SSH. Ao final, o default volta para o seguro.
# Sem serial não há log de oops: só a saída do SSH e o dmesg que o teste imprime.
# Requisito: a entrada de teste não pode carregar o aic8800 sozinha (no mainline os .ko ficam em
# /root/a733-testes/ko-<versão>), senão um travamento no boot repetiria a cada religamento.
# Uso: [ENTRY_HOST=<ip>] ENTRY_LABEL=<rótulo do extlinux> run-sem-serial.sh <teste> [timeout_s]
#      → logs/<data>-semserial-<teste>/
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
source "$LAB/lab.conf"
source "$LAB/vigia.sh"
t=${1:?uso: ENTRY_LABEL=<rótulo> run-sem-serial.sh <teste> [timeout_s]}; TO=${2:-1200}
E=${ENTRY_LABEL:?defina ENTRY_LABEL (ex.: teste-mem2g)}
[ -f "$LAB/testes/$t.sh" ] || { echo "ERRO: falta lab/testes/$t.sh"; exit 1; }
# Com o adaptador TTL ligado, religar sem TX em break pode deixar a placa sem partir (issue #10;
# aconteceu em 30/11/2026 18h37). Nesse caso usar run-sem-tx.sh, que segura o TX durante o corte.
[ -e "${SERIAL_DEV:-/dev/ttyUSB0}" ] && [ -z "${FORCA_SEM_SERIAL:-}" ] && {
    echo "ERRO: adaptador serial presente (${SERIAL_DEV:-/dev/ttyUSB0}); use lab/run-sem-tx.sh (ou FORCA_SEM_SERIAL=1)"; exit 1; }
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-semserial-$t"; mkdir -p "$OUT"; LOG="$OUT/teste-$t.txt"; : > "$LOG"
HT=${ENTRY_HOST:-${TEST_BOARD_HOST:-$BOARD_HOST}}   # ENTRY_HOST: IP da entrada (BSP = BOARD_HOST)
S="$BOARD_USER@$BOARD_HOST"; TH="$BOARD_USER@$HT"
# shellcheck disable=SC2086
SSHB() { ssh ${SSH_OPTS:-} -o ServerAliveInterval=10 -o ServerAliveCountMax=3 "$@"; }
espera_ssh() {  # espera_ssh <destino> <segundos>
    local fim=$(( $(date +%s) + $2 ))
    while [ "$(date +%s)" -lt $fim ]; do SSHB -o ConnectTimeout=5 "$1" true 2>/dev/null && return 0; sleep 5; done
    return 1
}
DEF_SEGURO="sed -i 's/^default .*/default seguro/' /boot/extlinux/extlinux.conf; sync"
echo "==> logs em $OUT"
SSHB "$S" "grep -q '^label $E\$' /boot/extlinux/extlinux.conf" \
    || { echo "FALHA: placa fora do seguro ou entrada '$E' inexistente"; exit 1; }
SSHB "$S" "mkdir -p /root/a733-testes" && scp ${SSH_OPTS:-} "$LAB/testes/$t.sh" "$S:/root/a733-testes/" || exit 1
CONF="$HOME/.config/a733-lab/$t.conf"
[ -f "$CONF" ] && scp ${SSH_OPTS:-} "$CONF" "$S:/root/a733-testes/$t.conf"
echo "==> default do extlinux → $E; religando pela tomada"
SSHB "$S" "sed -i 's/^default .*/default $E/' /boot/extlinux/extlinux.conf; grep '^default' /boot/extlinux/extlinux.conf; sync"
"$LAB/power.sh" cycle
volta() {
    echo "==> voltando ao seguro"
    if ! SSHB -o ConnectTimeout=10 "$TH" "rm -f /root/a733-testes/$t.conf; $DEF_SEGURO" 2>/dev/null; then
        echo "    sem SSH no kernel de teste: religando para tentar de novo"
        "$LAB/power.sh" cycle; espera_ssh "$TH" 240 \
            && SSHB "$TH" "rm -f /root/a733-testes/$t.conf; $DEF_SEGURO" \
            || { echo "ATENÇÃO: não consegui voltar o default — needs-human"; exit 3; }
    fi
    "$LAB/power.sh" cycle
    espera_ssh "$S" 240 && SSHB "$S" "uname -r; grep '^default' /boot/extlinux/extlinux.conf" && echo "    seguro OK" \
        || { echo "ATENÇÃO: placa não voltou ao seguro — needs-human"; exit 3; }
}
espera_ssh "$TH" 240 || { echo "FALHA: kernel de teste sem SSH"; volta; exit 3; }
SSHB "$TH" "uname -r" > "$OUT/uname.txt" 2>&1
# iperf pelo Wi-Fi: a placa anuncia o servidor na saída e a VM roda o cliente
( tail -n0 -F "$LOG" 2>/dev/null | while read -r tag ip s; do [ "$tag" = IPERF_SERVIDOR ] || continue  # sem grep: o do BusyBox não libera a saída por linha
    for dir in "" "-R"; do
        r=$(timeout $((s + 20)) iperf3 -c "$ip" -t "$s" $dir --connect-timeout 5000 -J 2>/dev/null | awk -F':[ \t]*' '/"bits_per_second"/ {v=$2} END {gsub(/[ ,]/,"",v); printf "%d", v/1e6}')
        [ -n "$dir" ] && n=placa_tx || n=placa_rx; echo "METRIC wifi_iperf_$n ${r:-0} Mbit/s"
    done > "$OUT/iperf-vm.txt"; break; done ) &
IPF=$!
echo "==> teste $t por SSH, sem serial (até ${TO}s)"
# shellcheck disable=SC2034  # VIGIA_HOST é lido por vigia.sh (source)
VIGIA_HOST=$HT
vigiado "$LOG" timeout "$TO" ssh ${SSH_OPTS:-} -o ServerAliveInterval=10 -o ServerAliveCountMax=3 "$TH" \
    "(while sleep 20; do echo BATIMENTO \$(cut -d' ' -f1 /proc/uptime); done) & B=\$!; IPERF_SERVER=$IPERF_SERVER IPERF_SECONDS=$IPERF_SECONDS sh /root/a733-testes/$t.sh 2>&1; kill \$B" \
    >> "$LOG" 2>&1
RC=$?
pkill -P $IPF 2>/dev/null; kill $IPF 2>/dev/null; [ -f "$OUT/iperf-vm.txt" ] && cat "$OUT/iperf-vm.txt" >> "$LOG"
[ $RC -eq 99 ] && echo "RESULT placa_travou FAIL (vigia: sem saída e sem ping)" | tee -a "$LOG"
grep -a -E '^(RESULT|METRIC|ETAPA) ' "$LOG" || echo "    (sem linhas RESULT; rc=$RC)"
grep -a -c -E 'Unable to handle|BUG: KASAN|Kernel panic|list_.*corruption' "$LOG" | sed 's/^/    oops na saída: /'
volta
