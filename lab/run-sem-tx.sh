#!/usr/bin/env bash
# Como o run-seguro.sh, mas durante o teste o TX da serial fica preso em break (0 V) e o teste roda
# por SSH. O RX continua gravando o serial.log (oops). Serve para separar o efeito do TX do
# adaptador em 3,3 V no trilho do Wi-Fi (issue #21) sem acesso físico. O GND continua ligado.
# A entrada é escolhida pela serial no U-Boot (TX normal); o break só começa com o Linux no ar.
# Uso: ENTRY=n [USBMON=bus] run-sem-tx.sh <teste> [timeout_s]   → logs/<data>-semtx-<teste>/
# USBMON=1: grava na VM (usbmon.txt) o tráfego do barramento USB 1 (hub e Wi-Fi) durante o teste,
# por SSH, para sobreviver a um panic.
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
source "$LAB/vigia.sh"
t=${1:?uso: ENTRY=n run-sem-tx.sh <teste> [timeout_s]}; TO=${2:-1200}
E=${ENTRY:?defina ENTRY (entrada do menu do teste)}
[ -f "$LAB/testes/$t.sh" ] || { echo "ERRO: falta lab/testes/$t.sh"; exit 1; }
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-semtx-$t"; mkdir -p "$OUT"; SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }
T="$BOARD_USER@$BOARD_HOST"
if [ "$E" = "$SAFE_ENTRY" ]; then H=$BOARD_HOST; else H=${TEST_BOARD_HOST:-$BOARD_HOST}; fi
TH="$BOARD_USER@$H"
# shellcheck disable=SC2034  # VIGIA_HOST é lido por vigia.sh (source)
VIGIA_HOST=$H
# shellcheck disable=SC2086
SSHB() { ssh ${SSH_OPTS:-} -o ServerAliveInterval=10 -o ServerAliveCountMax=3 "$@"; }
sync_placa() { SSHB -o ConnectTimeout=10 "$T" sync 2>/dev/null || true; }
echo "==> logs em $OUT"
check_board "$T" || exit 1
SSHB "$T" "mkdir -p /root/a733-testes" && scp ${SSH_OPTS:-} "$LAB/testes/$t.sh" "$T:/root/a733-testes/" \
    || { echo "FALHA ao copiar o teste (placa no kernel seguro?)"; exit 1; }
CONF="$HOME/.config/a733-lab/$t.conf"
# shellcheck disable=SC2086
[ -f "$CONF" ] && scp ${SSH_OPTS:-} "$CONF" "$T:/root/a733-testes/$t.conf"
volta_seguro() {
    echo "==> religando no kernel seguro"
    SSHB -o ConnectTimeout=10 "$TH" "rm -f /root/a733-testes/$t.conf; sync" 2>/dev/null
    CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt" \
        && echo "    seguro OK" || { echo "ATENÇÃO: placa não voltou ao seguro — needs-human"; exit 3; }
    SSHB -o ConnectTimeout=20 "$T" "rm -f /root/a733-testes/$t.conf" 2>/dev/null || true
}
echo "==> religando na entrada $E"
sync_placa
CON boot --entry "$E" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot.txt" \
    || { echo "FALHA no boot da entrada $E"; volta_seguro; exit 3; }
for _ in $(seq 1 30); do SSHB -o ConnectTimeout=5 "$TH" true 2>/dev/null && break; sleep 2; done
# break no console serial: sem SysRq (break + tecla dispararia um comando)
SSHB "$TH" "echo 0 > /proc/sys/kernel/sysrq; uname -r" > "$OUT/uname.txt" 2>&1 \
    || { echo "FALHA: sem SSH em $H"; volta_seguro; exit 3; }
MON=""
if [ -n "${USBMON:-}" ]; then
    SSHB "$TH" "modprobe usbmon; mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug" 2>&1 | tail -2
    SSHB "$TH" "cat /sys/kernel/debug/usb/usbmon/${USBMON}u" > "$OUT/usbmon.txt" 2>&1 & MON=$!
fi
PARAR="$OUT/.parar"
CON escuta --log "$SER" --timeout $((TO + 60)) --parar "$PARAR" & ESC=$!
sleep 2
# iperf pelo Wi-Fi: igual ao run-seguro.sh (a placa anuncia; a VM roda o cliente)
( tail -n0 -F "$SER" 2>/dev/null | while read -r tag ip s; do [ "$tag" = IPERF_SERVIDOR ] || continue  # sem grep: o do BusyBox não libera a saída por linha
    s=${s%$'\r'}; for dir in "" "-R"; do
        r=$(timeout $((s + 20)) iperf3 -c "$ip" -t "$s" $dir --connect-timeout 5000 -J 2>/dev/null | awk -F':[ \t]*' '/"bits_per_second"/ {v=$2} END {gsub(/[ ,]/,"",v); printf "%d", v/1e6}')
        [ -n "$dir" ] && n=placa_tx || n=placa_rx; echo "METRIC wifi_iperf_$n ${r:-0} Mbit/s"
    done > "$OUT/iperf-vm.txt"; break; done ) &
IPF=$!
echo "==> teste $t por SSH, TX em break (até ${TO}s)"
# a saída vai também para a serial da placa (RX do adaptador): batimento do vigia e IPERF_SERVIDOR
vigiado "$SER" timeout "$TO" ssh ${SSH_OPTS:-} -o ServerAliveInterval=10 -o ServerAliveCountMax=3 "$TH" \
    "(while sleep 20; do echo BATIMENTO \$(cut -d' ' -f1 /proc/uptime) > /dev/ttyS0; done) & B=\$!; IPERF_SERVER=$IPERF_SERVER IPERF_SECONDS=$IPERF_SECONDS sh /root/a733-testes/$t.sh 2>&1 | tee /dev/ttyS0; kill \$B" \
    > "$OUT/teste-$t.txt" 2>&1
RC=$?
touch "$PARAR"; wait $ESC 2>/dev/null
[ -n "$MON" ] && { kill $MON 2>/dev/null; echo "    usbmon: $(wc -l < "$OUT/usbmon.txt") linhas"; }
pkill -P $IPF 2>/dev/null; kill $IPF 2>/dev/null; [ -f "$OUT/iperf-vm.txt" ] && cat "$OUT/iperf-vm.txt" >> "$OUT/teste-$t.txt"
[ $RC -eq 99 ] && echo "RESULT placa_travou FAIL (vigia: sem serial e sem ping)" | tee -a "$OUT/teste-$t.txt"
grep -E '^(RESULT|METRIC|ETAPA) ' "$OUT/teste-$t.txt" || echo "    (sem linhas RESULT; rc=$RC — ver serial.log)"
grep -a -c -E 'Unable to handle|BUG: KASAN|Kernel panic' "$SER" | sed 's/^/    oops no serial.log: /'
volta_seguro
