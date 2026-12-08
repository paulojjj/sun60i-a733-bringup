#!/usr/bin/env bash
# Offline test of packaging/a733-extlinux/a733-extlinux-update (#53), no board, no root:
# a fake sysroot with the board's extlinux.conf (fixture copied 2026-12-07), then
# install k1 -> install k2 -> remove k1 -> rerun (idempotent) -> version order -> package Version order -> no p3.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
UPD="$ROOT/packaging/a733-extlinux/a733-extlinux-update"
FIX="$ROOT/packaging/a733-extlinux/test/extlinux.conf.board-20261207"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export SYSROOT="$T" A733_PARTUUID=11111111-2222-3333-4444-555555555555
mkdir -p "$T/mnt/p3/boot/extlinux" "$T/boot"
cp "$FIX" "$T/mnt/p3/boot/extlinux/extlinux.conf"
CONF="$T/mnt/p3/boot/extlinux/extlinux.conf"
fail() { echo "FAIL: $*"; exit 1; }
inst() { echo "img $1" > "$T/boot/vmlinuz-$1"; mkdir -p "$T/usr/lib/linux-image-$1/allwinner"
         echo "dtb $1" > "$T/usr/lib/linux-image-$1/allwinner/sun60i-a733-cubie-a7a.dtb"; }
outside() { awk '/^## BEGIN a733-extlinux/{s=1} !s{print} /^## END a733-extlinux/{s=0}' "$CONF"; }
K1=7.4.0-rc1-a733bringup-r1+; K2=7.4.0-rc1-a733bringup-r2+

inst "$K1"; sh "$UPD" >/dev/null
grep -q "^label trixie-pkg$" "$CONF" || fail "1: no trixie-pkg"
grep -q "trixie-pkg-prev" "$CONF" && fail "1: unexpected prev"
grep -q "linux /boot/trixie-pkg/$K1/Image" "$CONF" || fail "1: wrong kernel"
cmp -s <(outside) "$FIX" || fail "1: text outside the block changed"
echo "ok 1: one kernel -> trixie-pkg only, rest of the file untouched"

inst "$K2"; sh "$UPD" >/dev/null
sed -n '/^label trixie-pkg$/,/^label/p' "$CONF" | grep -q "/$K2/Image" || fail "2: newest is not k2"
sed -n '/^label trixie-pkg-prev$/,$p' "$CONF" | grep -q "/$K1/Image" || fail "2: prev is not k1"
[ "$(grep -c '^## BEGIN a733-extlinux' "$CONF")" = 1 ] || fail "2: block duplicated"
grep -q "root=PARTUUID=$A733_PARTUUID " "$CONF" || fail "2: append"
cmp -s "$T/mnt/p3/boot/trixie-pkg/$K2/Image" "$T/boot/vmlinuz-$K2" || fail "2: image copy"
echo "ok 2: two kernels -> trixie-pkg = k2, trixie-pkg-prev = k1"

rm -rf "$T/boot/vmlinuz-$K1" "$T/usr/lib/linux-image-$K1"; sh "$UPD" >/dev/null
grep -q "trixie-pkg-prev" "$CONF" && fail "3: prev still there"
[ -e "$T/mnt/p3/boot/trixie-pkg/$K1" ] && fail "3: k1 copy not removed"
cmp -s <(outside) "$FIX" || fail "3: text outside the block changed"
echo "ok 3: remove k1 -> only trixie-pkg = k2, k1 copy deleted"

cp "$CONF" "$T/before"; sh "$UPD" >/dev/null
cmp -s "$CONF" "$T/before" || fail "4: not idempotent"
echo "ok 4: idempotent"
inst "$K1"; sh "$UPD" >/dev/null   # reinstall the OLDER kernel after k2
sed -n '/^label trixie-pkg$/,/^label/p' "$CONF" | grep -q "/$K2/Image" || fail "5: reinstalled old k1 became newest"
echo "ok 5: newest is chosen by version (-r2 > -r1), not by install time"

# 5b: package Version (build time) beats the release string. Fake dpkg-query: k2 built before k3,
# k3's release string sorts LOWER (base change).
K3=7.3.0-a733bringup-r1+; inst "$K3"; mkdir -p "$T/bin"
cat > "$T/bin/dpkg-query" <<'Q'
#!/bin/sh
for a; do p=$a; done
case $p in *-r2+) echo 20261207010000+gaaaaaaa ;; *7.3.0*) echo 20261207020000+gbbbbbbb ;; *) exit 1 ;; esac
Q
chmod +x "$T/bin/dpkg-query"; PATH="$T/bin:$PATH" sh "$UPD" >/dev/null
sed -n '/^label trixie-pkg$/,/^label/p' "$CONF" | grep -q "/$K3/Image" || fail "5b: newer build k3 is not newest"
sed -n '/^label trixie-pkg-prev$/,$p' "$CONF" | grep -q "/$K2/Image" || fail "5b: prev is not k2"
rm -rf "${T:?}/bin" "$T/boot/vmlinuz-$K3" "$T/usr/lib/linux-image-$K3"; sh "$UPD" >/dev/null
echo "ok 5b: newest is chosen by package Version (build time) when dpkg-query knows it"

mv "$T/mnt/p3/boot/extlinux" "$T/mnt/p3/boot/extlinux.away"
out=$(sh "$UPD" 2>&1) || fail "6: must not fail without the boot partition"
echo "$out" | grep -q WARNING || fail "6: no warning"
echo "ok 6: boot partition missing -> warning, exit 0 (apt is not broken)"
echo "ALL OK"
