#!/usr/bin/env bash
# Builds the AIC8800 USB Wi-Fi driver (out of tree) against a kernel built by scripts/build.sh,
# for the aic8800-usb-modules-<krel> package made by scripts/mkdeb.py (#61, option 2: prebuilt
# modules instead of DKMS on the board).
#
# Source: Radxa's Debian packaging of the vendor driver, pinned tag, with its debian/patches
# applied (the same source as their aic8800-usb-dkms package), then patches-lab/aic8800/.
# The firmware is NOT built or shipped here: the package depends on Radxa's aic8800-firmware
# (no redistribution licence in the firmware directory).
#
# Usage: build-aic8800.sh <artifacts dir of build.sh>
#   WORK (default <repo>/work) must hold the kernel tree used for those artifacts: linux/, build/.
#   AIC_TAG, AIC_URL, CROSS_COMPILE (default aarch64-none-elf-) can be overridden.
# Output: <artifacts>/aic8800/{*.ko, info.txt}
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
ART=$(cd "${1:?usage: build-aic8800.sh <artifacts dir>}" && pwd)
WORK=$(cd "${WORK:-$ROOT/work}" && pwd)
AIC_URL=${AIC_URL:-https://github.com/radxa-pkg/aic8800}
AIC_TAG=${AIC_TAG:-5.0+git20260123.5f7be68d-11}
CROSS_COMPILE=${CROSS_COMPILE:-aarch64-none-elf-}
KMAKE=(make -C "$WORK/linux" O="$WORK/build" ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE")

KREL=$("${KMAKE[@]}" -s kernelrelease)
WANT=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
[ "$KREL" = "$WANT" ] || { echo "ERROR: tree in $WORK is $KREL, artifacts are $WANT" >&2; exit 1; }
[ -f "$WORK/build/Module.symvers" ] || { echo "ERROR: no Module.symvers in $WORK/build" >&2; exit 1; }
# Same name is not enough (#206): the kernel has no MODVERSIONS, so a module built against a tree
# with another config loads and reads kernel structs at the wrong offsets (2026-12-17: a CI build
# reconfigured the shared runner tree while trixie-rc3's modules were built; aic8800_fdrv read
# bNumConfigurations=166 and no wlan0 came up). The config must be the artifacts' one.
HAVE_CFG=$(grep -v '^CONFIG_LOCALVERSION=' "$WORK/build/.config" | sha256sum | cut -d' ' -f1)
WANT_CFG=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("config_sha256",""))' "$ART/manifest.json")
[ -z "$WANT_CFG" ] || [ "$HAVE_CFG" = "$WANT_CFG" ] || {
    echo "ERROR: tree config in $WORK ($HAVE_CFG) differs from the artifacts' ($WANT_CFG)" >&2; exit 1; }

SRC=$WORK/aic8800
rm -rf "$SRC"
git clone -q --depth 1 -b "$AIC_TAG" "$AIC_URL" "$SRC" 2>/dev/null
COMMIT=$(git -C "$SRC" rev-parse HEAD)
# Upstream mixes CRLF and LF files, and a Debian patch can span both kinds. Normalise sources and
# patches to LF before applying (line endings only; the code is unchanged). Dry run first.
find "$SRC/src" "$SRC/debian/patches" -type f \( -name '*.[ch]' -o -name Makefile -o -name Kconfig \
    -o -name '*.patch' \) -exec sed -i 's/\r$//' {} +
apply() {  # <dir> <patch>
    sed 's/\r$//' "$2" | patch -d "$1" -p1 -s --dry-run > /dev/null 2>&1 \
        || { echo "ERROR: $2 does not apply" >&2; exit 1; }
    sed 's/\r$//' "$2" | patch -d "$1" -p1 -s
}
while read -r p; do
    case $p in ''|\#*) continue ;; esac
    apply "$SRC" "$SRC/debian/patches/$p"
done < "$SRC/debian/patches/series"
DRV=$SRC/src/USB/driver_fw/drivers
for p in "$ROOT"/patches-lab/aic8800/*.patch; do apply "$DRV/aic8800" "$p"; done

echo "==> building aic8800 $AIC_TAG for $KREL"
"${KMAKE[@]}" M="$DRV/aic8800" modules > "$WORK/aic8800-build.log" 2>&1 \
    || { tail -n 20 "$WORK/aic8800-build.log"; exit 1; }
"${KMAKE[@]}" M="$DRV/aic_btusb" modules >> "$WORK/aic8800-build.log" 2>&1 \
    || { tail -n 20 "$WORK/aic8800-build.log"; exit 1; }

OUTD=$ART/aic8800
rm -rf "$OUTD"; mkdir -p "$OUTD"
for ko in aic8800/aic_load_fw/aic_load_fw.ko aic8800/aic8800_fdrv/aic8800_fdrv.ko aic_btusb/aic_btusb.ko; do
    cp "$DRV/$ko" "$OUTD/"
    "${CROSS_COMPILE}strip" --strip-debug "$OUTD/$(basename "$ko")"
done
{
    echo "kernelrelease $KREL"
    echo "source $AIC_URL"
    echo "tag $AIC_TAG"
    echo "commit $COMMIT"
    printf 'lab_patches '; for p in "$ROOT"/patches-lab/aic8800/*.patch; do printf '%s ' "${p##*/}"; done; echo
} > "$OUTD/info.txt"
ls -l "$OUTD" | tail -n +2
