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
    # "--no-prereqs" (ours, not a b4 option): b4 shazam also applies the prerequisite series named
    # in the cover letter, even when the base already has them (#181: USB 2.0 host v3 lists the A733
    # DT v7, already in sunxi/for-next). For such a line use "b4 am" (no prerequisites) + "git am".
    noprereq=0; rest=()
    for o in ${opts[@]+"${opts[@]}"}; do
        if [ "$o" = --no-prereqs ]; then noprereq=1; else rest+=("$o"); fi
    done
    if [ "$noprereq" = 1 ]; then
        echo "--> b4 am ${rest[*]} $s (no prerequisites) + git am"
        T=$(mktemp -d)
        b4 am --add-link -o "$T" ${rest[@]+"${rest[@]}"} "$s"
        M=("$T"/*.mbx)
        [ ${#M[@]} -eq 1 ] || { echo "ERRO: b4 am did not produce one mbox for $s" >&2; exit 1; }
        git -c user.name="a733-bringup-build" -c user.email="build@localhost" -C "$SRC" am --3way "${M[0]}"
        rm -rf "$T"
        continue
    fi
    echo "--> b4 shazam ${opts[*]} $s"
    (
        cd "$SRC"
        GIT_COMMITTER_NAME="a733-bringup-build" GIT_COMMITTER_EMAIL="build@localhost" \
            b4 shazam --add-link ${opts[@]+"${opts[@]}"} "$s"
    )
done
