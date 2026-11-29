#!/usr/bin/env bash
# Liga/desliga a placa pela tomada inteligente. Uso: power.sh on|off|cycle
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab.conf.example
source "$LAB/lab.conf"

if [ -z "${POWER_ON_CMD:-}" ] || [ -z "${POWER_OFF_CMD:-}" ]; then
    echo "ERRO: POWER_ON_CMD/POWER_OFF_CMD não configurados em lab/lab.conf." >&2
    echo "Sem controle de energia o lab não é autônomo: rotule a issue com needs-human." >&2
    exit 2
fi

case "${1:-}" in
    on)    eval "$POWER_ON_CMD" >/dev/null ;;
    off)   eval "$POWER_OFF_CMD" >/dev/null ;;
    cycle) eval "$POWER_OFF_CMD" >/dev/null; sleep "${POWER_OFF_SECONDS:-5}"; eval "$POWER_ON_CMD" >/dev/null ;;
    *)     echo "uso: $0 on|off|cycle" >&2; exit 1 ;;
esac
echo "energia: $1"
