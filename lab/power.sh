#!/usr/bin/env bash
# Liga/desliga a placa pela tomada inteligente. Uso: power.sh on|off|cycle
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"

if [ -z "${POWER_ON_CMD:-}" ] || [ -z "${POWER_OFF_CMD:-}" ]; then
    echo "ERRO: POWER_ON_CMD/POWER_OFF_CMD não configurados em $LAB_CONF." >&2
    echo "Sem controle de energia o lab não é autônomo: rotule a issue com needs-human." >&2
    exit 2
fi

# With the adapter's TX idle at 3.3 V the board is not fully off during the cut and may not start again
# (finding 0003, issue #10). So the cut holds TX low (break), and there is no cut without the adapter:
# an adapter lost by this VM may still be wired and powered. Set NO_SERIAL_ADAPTER=1 only if it is
# physically disconnected from the board.
need_serial() {
    if [ "${NO_SERIAL_ADAPTER:-0}" = 1 ]; then
        [ ! -e "${SERIAL_DEV:-}" ] && return 0
        echo "ERROR: NO_SERIAL_ADAPTER=1, but ${SERIAL_DEV} exists (issue #10)." >&2
        exit 3
    fi
    [ -c "${SERIAL_DEV:-}" ] && return 0
    echo "ERROR: serial adapter '${SERIAL_DEV:-}' not found: not cutting the power (issue #10)." >&2
    exit 3
}

cycle() {
    if [ "${NO_SERIAL_ADAPTER:-0}" = 1 ]; then
        # Whatever the off command returns, never leave the board without power.
        local rc=0
        ( eval "$POWER_OFF_CMD" ) >/dev/null || rc=$?
        sleep "${POWER_OFF_SECONDS:-5}"
        eval "$POWER_ON_CMD" >/dev/null
        return "$rc"
    fi
    python3 "$LAB/console.py" power --log "${POWER_LOG:-/dev/null}"
}

case "${1:-}" in
    on)    eval "$POWER_ON_CMD" >/dev/null ;;
    off)   need_serial; echo "WARNING: TX stays high while the board is off; prefer cycle (issue #10)" >&2
           eval "$POWER_OFF_CMD" >/dev/null ;;
    cycle) need_serial; cycle ;;
    *)     echo "uso: $0 on|off|cycle" >&2; exit 1 ;;
esac
echo "energia: $1"
