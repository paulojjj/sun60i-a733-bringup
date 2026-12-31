#!/usr/bin/env bash
# Installs the packaged kernel on the trixie root (#53). The board must be RUNNING trixie
# (entry trixie or trixie-pkg*, host TEST_BOARD_HOST) with p3 mounted on /mnt/p3.
# Uses apt, so the a733-extlinux hook adds/updates the entries trixie-pkg / trixie-pkg-prev in
# p3's extlinux.conf. It never changes "default" nor any other entry.
# Usage: deploy-deb.sh <dir with linux-image-*.deb and a733-extlinux_*.deb>   (scripts/mkdeb.py)
# Optional in the same dir, installed too: aic8800-usb-modules-*.deb (Wi-Fi, #61) and Radxa's
# aic8800-firmware_*.deb (needed by it if the board does not have it yet).
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
only_a7a deploy-deb.sh
# The trixie root has its own address (profile trixie), not the test entry's (#53).
TEST_BOARD_HOST=$(LAB=$LAB; source "$LAB/profiles/trixie.conf"; echo "$TEST_BOARD_HOST")
D=${1:?usage: deploy-deb.sh <dir with the .deb files>}
shopt -s nullglob
K=("$D"/linux-image-*_arm64.deb); H=("$D"/a733-extlinux_*_all.deb)
if [ ${#K[@]} -ne 1 ] || [ ${#H[@]} -ne 1 ]; then
    echo "ERROR: need exactly 1 linux-image and 1 a733-extlinux .deb in $D" >&2; exit 1
fi
T="$BOARD_USER@${TEST_BOARD_HOST:?TEST_BOARD_HOST in lab.conf}"
# shellcheck disable=SC2086
SSH() { ssh $SSH_OPTS "$T" "$@"; }
check_board "$T" || exit 1
SSH 'grep -q trixie /etc/os-release && mountpoint -q /mnt/p3' \
    || { echo "ERROR: $T is not on trixie with p3 on /mnt/p3" >&2; exit 1; }
SSH 'mkdir -p /root/a733-debs && rm -f /root/a733-debs/*.deb'
W=(); for f in "$D"/aic8800-usb-modules-*_arm64.deb "$D"/aic8800-firmware_*.deb; do [ -e "$f" ] && W+=("$f"); done
# shellcheck disable=SC2086
scp $SSH_OPTS "${H[0]}" "${K[0]}" "${W[@]}" "$T:/root/a733-debs/"
SSH "cp /mnt/p3/boot/extlinux/extlinux.conf /root/a733-debs/extlinux.conf.before"
SSH "apt-get install -y --allow-downgrades /root/a733-debs/*.deb"
SSH "diff -u /root/a733-debs/extlinux.conf.before /mnt/p3/boot/extlinux/extlinux.conf || true; sync"
echo "==> Installed. Entries: trixie-pkg (new) and trixie-pkg-prev (previous, if any)."
