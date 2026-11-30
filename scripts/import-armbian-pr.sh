#!/usr/bin/env bash
# Reimporta a fila de patches do A733 do Armbian PR #10712 num commit específico.
# Uso: scripts/import-armbian-pr.sh <commit-ou-ref> [diretório-de-origem]
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
REF=${1:?uso: import-armbian-pr.sh <commit|refs/pull/10712/head>}
SUB=${2:-patch/kernel/archive/sun60iw2-7.2}
EXCLUDE='/00(52|53|55|56)-'
DEST="$ROOT/vendor/armbian-pr10712"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
git -C "$TMP" init -q
git -C "$TMP" remote add o https://github.com/armbian/build
git -C "$TMP" fetch -q --depth 1 --filter=blob:none o "$REF"
git -C "$TMP" sparse-checkout set --no-cone "$SUB/*"
git -C "$TMP" checkout -q FETCH_HEAD

find "$DEST" -name '*.patch' -delete
for f in "$TMP/$SUB"/*.patch; do
    if echo "$f" | grep -qE "$EXCLUDE"; then continue; fi
    cp "$f" "$DEST/"
done
echo "Importado $(git -C "$TMP" rev-parse HEAD): $(find "$DEST" -name '*.patch' | wc -l) patches."
echo "Atualize o commit em vendor/armbian-pr10712/README.md e abra PR (gate humano)."
