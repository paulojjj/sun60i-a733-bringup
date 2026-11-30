#!/usr/bin/env bash
# Aplica as séries de series.txt na árvore do kernel indicada, com b4 shazam.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=${1:?uso: apply-series.sh <árvore-do-kernel>}

# Cada linha: <message-id> [opções do b4 shazam, ex.: -P 1-4]. '#' começa comentário.
mapfile -t SERIES < <(sed -e 's/#.*$//' -e 's/[[:space:]]*$//' "$ROOT/series.txt" | grep -vE '^[[:space:]]*$' || true)
if [ ${#SERIES[@]} -eq 0 ]; then
    echo "(nenhuma série em series.txt)"
    exit 0
fi

command -v b4 >/dev/null || { echo "ERRO: b4 não instalado (pip install b4)" >&2; exit 1; }

for line in "${SERIES[@]}"; do
    read -r -a parts <<< "$line"
    s=${parts[0]}
    opts=("${parts[@]:1}")
    echo "--> b4 shazam ${opts[*]} $s"
    (
        cd "$SRC"
        GIT_COMMITTER_NAME="a733-bringup-build" GIT_COMMITTER_EMAIL="build@localhost" \
            b4 shazam --add-link ${opts[@]+"${opts[@]}"} "$s"
    )
done
