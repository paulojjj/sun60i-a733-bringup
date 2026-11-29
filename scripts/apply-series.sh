#!/usr/bin/env bash
# Aplica as séries de series.txt na árvore do kernel indicada, com b4 shazam.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=${1:?uso: apply-series.sh <árvore-do-kernel>}

mapfile -t SERIES < <(grep -vE '^[[:space:]]*(#|$)' "$ROOT/series.txt" || true)
if [ ${#SERIES[@]} -eq 0 ]; then
    echo "(nenhuma série em series.txt)"
    exit 0
fi

command -v b4 >/dev/null || { echo "ERRO: b4 não instalado (pip install b4)" >&2; exit 1; }

for s in "${SERIES[@]}"; do
    echo "--> b4 shazam $s"
    (
        cd "$SRC"
        GIT_COMMITTER_NAME="a733-bringup-build" GIT_COMMITTER_EMAIL="build@localhost" \
            b4 shazam --add-link "$s"
    )
done
