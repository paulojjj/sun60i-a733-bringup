# shellcheck shell=bash
# Incluído (source) por run.sh e run-seguro.sh. Vigia de travamento da placa.
# vigiado <serial.log> <comando...>: roda o comando (normalmente `console.py exec`) e o aborta se
# a placa travar. Travada = serial sem bytes novos há VIGIA_SILENCIO s E sem resposta a ping em
# VIGIA_PINGS tentativas seguidas. Silêncio com ping ok (sleep, iperf) não conta.
# Os runners põem um BATIMENTO na serial a cada 20 s durante o teste: um teste que mexe na rota
# para a VM (ping falha) mas segue vivo não é dado como travado (falso positivo de 30/11, achado 0008).
# Retorno: o do comando, ou 99 se abortou por travamento (escreve "TRAVOU" no serial.log).
VIGIA_SILENCIO=${VIGIA_SILENCIO:-60}
VIGIA_PINGS=${VIGIA_PINGS:-3}
vigiado() {
    local ser=$1; shift
    "$@" & local pid=$! falhas=0 agora idade
    while kill -0 "$pid" 2>/dev/null; do
        sleep 10
        agora=$(date +%s); idade=$(( agora - $(stat -c %Y "$ser" 2>/dev/null || echo "$agora") ))
        if [ "$idade" -ge "$VIGIA_SILENCIO" ] && ! ping -c1 -W2 "${VIGIA_HOST:-$BOARD_HOST}" >/dev/null 2>&1; then
            falhas=$((falhas + 1))
        else
            falhas=0
        fi
        if [ "$falhas" -ge "$VIGIA_PINGS" ]; then
            echo "[lab $(date +%T)] TRAVOU: serial sem saída há ${idade}s e placa sem ping" | tee -a "$ser" >&2
            kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
            return 99
        fi
    done
    wait "$pid"
}
