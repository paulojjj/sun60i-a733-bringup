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

# ccache, when installed (USE_CCACHE=0 turns it off): a new worktree reuses the objects of the others.
# Relative paths (base_dir) and no build directory in the hash allow hits across worktrees.
MAKE_CC=()
if [ "${USE_CCACHE:-1}" = 1 ] && command -v ccache >/dev/null; then
    export CCACHE_BASEDIR=${CCACHE_BASEDIR:-$WORK} CCACHE_NOHASHDIR=${CCACHE_NOHASHDIR:-1}
    MAKE_CC=("CC=ccache ${CROSS_COMPILE:-}gcc")
fi

die() { echo "ERRO: $*" >&2; exit 1; }

# FAST=1: lab test kernels only, never a release. No debug info, and with FAST_MODULES=<lsmod output of
# the board> only the modules in that list (the others are not built). The kernel release ends in -fast
# and the manifest says so. The default build does not change.
FAST=${FAST:-0}
case $FAST in 0|1) ;; *) die "FAST must be 0 or 1." ;; esac
if [ "$FAST" = 1 ]; then
    [ "${GITHUB_REF_TYPE:-}" != tag ] || die "FAST=1 is not allowed for a release tag."
    [ -z "${FAST_MODULES:-}" ] || [ -s "$FAST_MODULES" ] || die "FAST_MODULES=$FAST_MODULES is missing or empty."
else
    [ -z "${FAST_MODULES:-}" ] || die "FAST_MODULES needs FAST=1."
fi

[ "$BASE_REF" != "DEFINIR" ] || die "BASE_REF não definido em base.conf (decisão pendente, gate humano)."

GIT_ID=(-c user.name="a733-bringup-build" -c user.email="build@localhost")

echo "==> Base: $BASE_REPO @ $BASE_REF"
# BASE_REF pode ser tag, branch ou SHA completo (40 hex). `git clone --branch` não aceita SHA,
# então nesse caso a árvore nasce com `git init` e o commit vem por `fetch --depth 1 <sha>`.
IS_SHA=0; [[ "$BASE_REF" =~ ^[0-9a-f]{40}$ ]] && IS_SHA=1
if [ ! -d "$SRC/.git" ] && [ "$IS_SHA" = 1 ]; then
    mkdir -p "$SRC"
    git -C "$SRC" init -q
    git -C "$SRC" remote add origin "$BASE_REPO"
fi
if [ ! -d "$SRC/.git" ]; then
    mkdir -p "$WORK"
    git clone --depth 1 --branch "$BASE_REF" "$BASE_REPO" "$SRC"
else
    # A base pode ter mudado de repositório (base.conf): o origin acompanha.
    git -C "$SRC" remote set-url origin "$BASE_REPO"
    git -C "$SRC" fetch --depth 1 origin "refs/tags/$BASE_REF:refs/tags/$BASE_REF" 2>/dev/null \
        || git -C "$SRC" fetch --depth 1 origin "$BASE_REF"
    # A failed build leaves an am session behind; "am --abort" needs a committer identity (GIT_ID)
    # and the directory is removed anyway, otherwise every later build fails at the first series.
    git "${GIT_ID[@]}" -C "$SRC" am --abort 2>/dev/null || true
    rm -rf "$SRC/.git/rebase-apply" "$SRC/.git/rebase-merge"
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

# Optional named profile (e.g. PROFILE=release): profiles/<name>/patches/*.patch applied after
# patches/, and profiles/<name>/*.config merged after config/*.config. See profiles/<name>/README.md.
PROFILE=${PROFILE:-}
PROFILE_CONFIGS=()
if [ -n "$PROFILE" ]; then
    PDIR="$ROOT/profiles/$PROFILE"
    [ -d "$PDIR" ] || { echo "ERRO: perfil $PROFILE não existe ($PDIR)" >&2; exit 1; }
    echo "==> Perfil $PROFILE"
    PP=("$PDIR"/patches/*.patch)
    [ ${#PP[@]} -gt 0 ] && git "${GIT_ID[@]}" -C "$SRC" am --3way "${PP[@]}"
    PROFILE_CONFIGS=("$PDIR"/*.config)
fi

# KREL_SUFFIX (e.g. -r2) makes the kernel release unique, so that two packaged kernels can be
# installed side by side (#53: newest + fallback boot entries).
# A CI build of a release tag (GITHUB_REF_TYPE=tag) gets the tag as suffix when KREL_SUFFIX is
# unset: every release then has its own kernel release, because dpkg cannot upgrade a package of
# the same kernel release on the FAT /boot (#209, finding 0037). trixie-rc4 -> -trixie-rc4.
# An explicit KREL_SUFFIX (even empty) wins, e.g. to rebuild modules for an older build.
if [ -z "${KREL_SUFFIX+set}" ] && [ "${GITHUB_REF_TYPE:-}" = tag ]; then
    # Debian package names allow only [a-z0-9+.-]; the kernel release is part of them.
    TAG=$(printf '%s' "${GITHUB_REF_NAME:?GITHUB_REF_NAME unset on a tag build}" \
        | tr 'A-Z' 'a-z' | tr -c 'a-z0-9.+-' '-')
    KREL_SUFFIX="-$TAG"
    echo "==> Tag build $GITHUB_REF_NAME: KREL_SUFFIX=$KREL_SUFFIX"
fi
[ "$FAST" = 0 ] || KREL_SUFFIX="${KREL_SUFFIX:-}-fast"
echo "==> Configuração"
mkdir -p "$BLD"
if [ -n "${BASE_CONFIG:-}" ]; then
    cp "$ROOT/$BASE_CONFIG" "$BLD/.config"
else
    make -C "$SRC" O="$BLD" ${MAKE_CC[@]+"${MAKE_CC[@]}"} defconfig >/dev/null
fi
"$SRC/scripts/kconfig/merge_config.sh" -m -O "$BLD" "$BLD/.config" "$ROOT"/config/*.config ${PROFILE_CONFIGS[@]+"${PROFILE_CONFIGS[@]}"}
make -C "$SRC" O="$BLD" ${MAKE_CC[@]+"${MAKE_CC[@]}"} olddefconfig >/dev/null
if [ "$FAST" = 1 ]; then
    echo "==> FAST=1: no debug info${FAST_MODULES:+, modules of $FAST_MODULES}"
    "$SRC/scripts/config" --file "$BLD/.config" --disable DEBUG_INFO_DWARF5 --disable DEBUG_INFO_DWARF4 \
        --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT --enable DEBUG_INFO_NONE
    make -C "$SRC" O="$BLD" ${MAKE_CC[@]+"${MAKE_CC[@]}"} olddefconfig >/dev/null
    # "yes ''" takes the default for every question
    [ -z "${FAST_MODULES:-}" ] || { yes '' || true; } | \
        make -C "$SRC" O="$BLD" ${MAKE_CC[@]+"${MAKE_CC[@]}"} LSMOD="$(realpath "$FAST_MODULES")" localmodconfig >/dev/null
fi
"$SRC/scripts/config" --file "$BLD/.config" --set-str LOCALVERSION "${LOCALVERSION}${KREL_SUFFIX:-}" --disable LOCALVERSION_AUTO

echo "==> Compilando com $JOBS jobs"
make -C "$SRC" O="$BLD" ${MAKE_CC[@]+"${MAKE_CC[@]}"} -j"$JOBS" Image dtbs modules

echo "==> Empacotando em $OUT"
rm -rf "$OUT"; mkdir -p "$OUT/dtbs"
cp "$BLD/arch/arm64/boot/Image" "$OUT/"
cp "$BLD"/arch/arm64/boot/dts/allwinner/sun60i-*.dtb "$OUT/dtbs/" 2>/dev/null || echo "AVISO: nenhum DTB sun60i gerado"
cp "$BLD/.config" "$OUT/config"
# Every commit on top of the base, oldest first: the patch list of this kernel (DOD-KERN-01).
git -C "$SRC" log --reverse --format='%h %s' "$BASE_SHA"..HEAD > "$OUT/patches.txt"
STAGE=$(mktemp -d)
make -C "$SRC" O="$BLD" ${MAKE_CC[@]+"${MAKE_CC[@]}"} INSTALL_MOD_PATH="$STAGE" INSTALL_MOD_STRIP=1 modules_install >/dev/null
tar -C "$STAGE" -czf "$OUT/modules.tar.gz" lib
rm -rf "$STAGE"

KREL=$(make -s -C "$SRC" O="$BLD" ${MAKE_CC[@]+"${MAKE_CC[@]}"} kernelrelease)
REPO_SHA=$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo "desconhecido")
# kernel_tree (the source tree hash) and config_sha256 (the config without LOCALVERSION, which
# carries KREL_SUFFIX) do not depend on commit dates or the build name: two builds of the same
# inputs give the same values (DOD-KERN-01, scripts/compare-manifest.py).
cat > "$OUT/manifest.json" <<EOF
{
  "repo_sha": "$REPO_SHA",
  "base_repo": "$BASE_REPO",
  "base_ref": "$BASE_REF",
  "base_sha": "$BASE_SHA",
  "kernelrelease": "$KREL",
  "kernel_head": "$(git -C "$SRC" rev-parse HEAD)",
  "kernel_tree": "$(git -C "$SRC" rev-parse 'HEAD^{tree}')",
  "config_sha256": "$(grep -v '^CONFIG_LOCALVERSION=' "$BLD/.config" | sha256sum | cut -d' ' -f1)",
  "profile": "${PROFILE:-none}",
  "fast": $([ "$FAST" = 1 ] && echo true || echo false),
  "patch_count": $(wc -l < "$OUT/patches.txt"),
  "built_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
echo "==> Pronto: $KREL"
