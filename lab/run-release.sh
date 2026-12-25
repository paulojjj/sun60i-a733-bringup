#!/usr/bin/env bash
# REG-01 on a release build (DOD-REG-01/02): package it, install it on the trixie root as .deb and
# run the trixie battery. The same chain the lab ran by hand for r4-r6.
# Usage: run-release.sh <artifacts of PROFILE=release scripts/build.sh> [test ...]
#   WORK: kernel tree of those artifacts (for the AIC8800 modules), default <repo>/work.
#   AIC_FW_DEB: Radxa's aic8800-firmware .deb (default ~/a733-downloads/aic8800-5.0/aic-debs/).
# SOFT=1 (default, #206): the board must be RUNNING trixie (any trixie entry); the packages are
# installed there and the battery reboots into trixie-pkg by software (the plug only if a boot
# fails). SOFT=0: the old flow from the safe kernel, with power cycles.
# Exit status and resultado.json come from run.sh.
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$LAB/.." && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
only_a7a run-release.sh
ART=$(cd "${1:?usage: run-release.sh <artifacts> [test ...]}" && pwd); shift
AIC_FW_DEB=${AIC_FW_DEB:-$(ls "$HOME"/a733-downloads/aic8800-5.0/aic-debs/aic8800-firmware_*.deb 2>/dev/null | tail -1)}
TRIXIE_HOST=$(LAB=$LAB; source "$LAB/profiles/trixie.conf"; echo "$TEST_BOARD_HOST")
CON() { python3 "$LAB/console.py" "$@"; }
step() { echo "== $(date +%T) $*"; }
wait_ssh() { for _ in $(seq 40); do ssh ${SSH_OPTS:-} -o ConnectTimeout=3 -o BatchMode=yes "root@$1" true 2>/dev/null && return 0; sleep 5; done; return 1; }
LOG=$(mktemp -d)

step "AIC8800 modules + packages"
if [ ! -d "$ART/deb" ]; then
    WORK=${WORK:-$ROOT/work} "$ROOT/scripts/build-aic8800.sh" "$ART" > "$LOG/aic.log" 2>&1 || { tail -20 "$LOG/aic.log"; exit 1; }
    python3 "$ROOT/scripts/mkdeb.py" "$ART" "$ART/deb" > "$LOG/mkdeb.log" 2>&1 || { cat "$LOG/mkdeb.log"; exit 1; }
    [ -f "$AIC_FW_DEB" ] || { echo "ERROR: no aic8800-firmware .deb (AIC_FW_DEB)" >&2; exit 1; }
    cp "$AIC_FW_DEB" "$ART/deb/"
fi
ls "$ART/deb"

SOFT=${SOFT:-1}
if [ "$SOFT" = 1 ]; then
    step "install the packages on the running trixie"
    wait_ssh "$TRIXIE_HOST" || { echo "ERROR: board not on trixie ($TRIXIE_HOST); SOFT=0 starts from the safe kernel" >&2; exit 1; }
    "$LAB/deploy-deb.sh" "$ART/deb" || exit 1
    step "trixie battery (software reboots)"
    SOFT=1 "$LAB/run.sh" --profile trixie "$ART" "$@"
    exit $?
fi
step "boot the trixie root (packaged kernel entry) to install"
# shellcheck disable=SC2086
E=$(ssh ${SSH_OPTS:-} "$BOARD_USER@$BOARD_HOST" "awk '/^label /{n++} \$0==\"label trixie-pkg\"{print n; exit}' /boot/extlinux/extlinux.conf") \
    || { echo "ERROR: board not on the safe kernel" >&2; exit 1; }
CON boot --entry "$E" --power "$LAB/power.sh cycle" --log "$LOG/serial-install.log" > /dev/null || { echo "ERROR: trixie did not boot" >&2; exit 1; }
wait_ssh "$TRIXIE_HOST" || { echo "ERROR: no SSH on $TRIXIE_HOST" >&2; exit 1; }
back_to_safe() {
    step "back to the safe kernel"
    CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$LOG/serial-safe.log" > /dev/null
    wait_ssh "$BOARD_HOST" || { echo "ERROR: safe kernel not reachable" >&2; exit 1; }
}
step "install the packages"
# On failure, leave the board on the safe kernel (the next run expects it there).
"$LAB/deploy-deb.sh" "$ART/deb" || { back_to_safe; exit 1; }
back_to_safe
step "trixie battery"
"$LAB/run.sh" --profile trixie "$ART" "$@"
