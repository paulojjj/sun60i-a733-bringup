#!/bin/sh
# Runs ON THE BOARD (trixie, packaged kernel). DOD-KERN-03: kernel updates inside trixie.
# 1) the managed extlinux block (a733-extlinux-update, #73) has trixie-pkg = newest installed
#    kernel and trixie-pkg-prev = the previous one, with their files on p3;
# 2) `apt remove` of the oldest kernel that is neither running nor the fallback: the package goes,
#    its files leave p3 and the block still has both entries. KERN_REMOVE=0 skips step 2.
r() { echo "RESULT $1 $2 ${3:-}"; }
P3=/mnt/p3; CONF=$P3/boot/extlinux/extlinux.conf; RUN=$(uname -r)
[ -f "$CONF" ] || { r kern_entries FAIL "no $CONF (p3 not mounted?)"; exit 0; }
block() { sed -n '/^## BEGIN a733-extlinux/,/^## END a733-extlinux/p' "$CONF"; }
krel_of() { block | awk -v l="$1" '$1 == "label" {cur = $2} cur == l && $1 == "linux" {n = split($2, a, "/"); print a[n-1]; exit}'; }
pkgs() { dpkg-query -W -f '${Status} ${Package} ${Version}\n' 'linux-image-*a733*' 2>/dev/null | awk '$3 == "installed" {print $4, $5}'; }
echo "== installed kernel packages (package version)"; pkgs
echo "== managed block"; block
NEW=$(krel_of trixie-pkg); PREV=$(krel_of trixie-pkg-prev)
echo "running=$RUN trixie-pkg=$NEW trixie-pkg-prev=$PREV"
ok=1
[ "$NEW" = "$RUN" ] || { ok=0; echo "  trixie-pkg is not the running kernel"; }
[ -n "$PREV" ] && [ "$PREV" != "$NEW" ] || { ok=0; echo "  no distinct fallback entry"; }
for k in $NEW $PREV; do [ -f "$P3/boot/trixie-pkg/$k/Image" ] || { ok=0; echo "  missing $P3/boot/trixie-pkg/$k/Image"; }; done
[ $ok = 1 ] && r kern_entries PASS "new=$NEW prev=$PREV" || r kern_entries FAIL
[ "${KERN_REMOVE:-1}" = 1 ] || exit 0
OLD=$(pkgs | sed 's/^linux-image-//' | while read -r k v; do [ "$k" = "$NEW" ] || [ "$k" = "$PREV" ] || [ "$k" = "$RUN" ] || echo "$v $k"; done | sort -V | head -1 | cut -d' ' -f2)
[ -n "$OLD" ] || { r kern_remove FAIL "no third kernel to remove"; exit 0; }
echo "== apt remove linux-image-$OLD"
RM="linux-image-$OLD"
dpkg-query -W -f '${Status}\n' "aic8800-usb-modules-$OLD" 2>/dev/null | grep -q ' installed' && RM="$RM aic8800-usb-modules-$OLD"
# shellcheck disable=SC2086
DEBIAN_FRONTEND=noninteractive apt-get remove -y -q $RM 2>&1 | tail -5
gone=1
dpkg-query -W -f '${Status}\n' "linux-image-$OLD" 2>/dev/null | grep -q ' installed' && { gone=0; echo "  package still installed"; }
[ -e "$P3/boot/trixie-pkg/$OLD" ] && { gone=0; echo "  $P3/boot/trixie-pkg/$OLD still there"; }
block | grep -q "/$OLD/" && { gone=0; echo "  $OLD still in the block"; }
[ "$(krel_of trixie-pkg)" = "$NEW" ] && [ "$(krel_of trixie-pkg-prev)" = "$PREV" ] || { gone=0; echo "  entries changed"; }
[ $gone = 1 ] && r kern_remove PASS "removed $OLD; entries still $NEW / $PREV" || r kern_remove FAIL "$OLD"
