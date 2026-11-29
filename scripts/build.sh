#!/usr/bin/env bash
# Compila o kernel de teste: base.conf + series.txt + patches/ + config/*.config
# Saída em $OUT (padrão ./out): Image, dtbs/, modules.tar.gz, config, manifest.json
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=../base.conf
source "$ROOT/base.conf"

WORK=${WORK:-$ROOT/work}
OUT=${OUT:-$ROOT/out}
SRC=$WORK/linux
BLD=$WORK/build
JOBS=${JOBS:-$(nproc)}

export ARCH=arm64
if [ "$(uname -m)" != "aarch64" ]; then
    export CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
fi

die() { echo "ERRO: $*" >&2; exit 1; }

[ "$BASE_REF" != "DEFINIR" ] || die "BASE_REF não definido em base.conf (decisão pendente, gate humano)."

GIT_ID=(-c user.name="a733-bringup-build" -c user.email="build@localhost")

echo "==> Base: $BASE_REPO @ $BASE_REF"
if [ ! -d "$SRC/.git" ]; then
    mkdir -p "$WORK"
    git clone --depth 1 --branch "$BASE_REF" "$BASE_REPO" "$SRC"
else
    git -C "$SRC" fetch --depth 1 origin "refs/tags/$BASE_REF:refs/tags/$BASE_REF" 2>/dev/null \
        || git -C "$SRC" fetch --depth 1 origin "$BASE_REF"
    git -C "$SRC" am --abort 2>/dev/null || true
    git -C "$SRC" reset --hard FETCH_HEAD 2>/dev/null || git -C "$SRC" reset --hard "$BASE_REF"
    git -C "$SRC" clean -fdq
fi
BASE_SHA=$(git -C "$SRC" rev-parse HEAD)

shopt -s nullglob
for vd in ${VENDOR_DIRS:-}; do
    echo "==> Fila de terceiros: $vd"
    VP=("$ROOT/$vd"/*.patch)
    [ ${#VP[@]} -gt 0 ] && git "${GIT_ID[@]}" -C "$SRC" am --3way "${VP[@]}"
done

echo "==> Séries externas (series.txt)"
"$ROOT/scripts/apply-series.sh" "$SRC"

echo "==> Patches locais"
PATCHES=("$ROOT"/patches/*.patch)
if [ ${#PATCHES[@]} -gt 0 ]; then
    git "${GIT_ID[@]}" -C "$SRC" am --3way "${PATCHES[@]}"
fi

echo "==> Configuração"
mkdir -p "$BLD"
if [ -n "${BASE_CONFIG:-}" ]; then
    cp "$ROOT/$BASE_CONFIG" "$BLD/.config"
else
    make -C "$SRC" O="$BLD" defconfig >/dev/null
fi
"$SRC/scripts/kconfig/merge_config.sh" -m -O "$BLD" "$BLD/.config" "$ROOT"/config/*.config
make -C "$SRC" O="$BLD" olddefconfig >/dev/null
"$SRC/scripts/config" --file "$BLD/.config" --set-str LOCALVERSION "$LOCALVERSION" --disable LOCALVERSION_AUTO

echo "==> Compilando com $JOBS jobs"
make -C "$SRC" O="$BLD" -j"$JOBS" Image dtbs modules

echo "==> Empacotando em $OUT"
rm -rf "$OUT"; mkdir -p "$OUT/dtbs"
cp "$BLD/arch/arm64/boot/Image" "$OUT/"
cp "$BLD"/arch/arm64/boot/dts/allwinner/sun60i-*.dtb "$OUT/dtbs/" 2>/dev/null || echo "AVISO: nenhum DTB sun60i gerado"
cp "$BLD/.config" "$OUT/config"
STAGE=$(mktemp -d)
make -C "$SRC" O="$BLD" INSTALL_MOD_PATH="$STAGE" INSTALL_MOD_STRIP=1 modules_install >/dev/null
tar -C "$STAGE" -czf "$OUT/modules.tar.gz" lib
rm -rf "$STAGE"

KREL=$(make -s -C "$SRC" O="$BLD" kernelrelease)
REPO_SHA=$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo "desconhecido")
cat > "$OUT/manifest.json" <<EOF
{
  "repo_sha": "$REPO_SHA",
  "base_repo": "$BASE_REPO",
  "base_ref": "$BASE_REF",
  "base_sha": "$BASE_SHA",
  "kernelrelease": "$KREL",
  "kernel_head": "$(git -C "$SRC" rev-parse HEAD)",
  "built_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
echo "==> Pronto: $KREL"
