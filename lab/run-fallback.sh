#!/usr/bin/env bash
# DOD-KERN-03: boot the fallback entry of the packaged kernels (trixie-pkg-prev, #73) once and check
# that it runs the kernel the menu says, then go back to the safe kernel.
# Runs on the VM with the serial adapter; the board must be on the safe kernel (p3 = boot partition).
# Output: logs/<date>-fallback/ (serial.log, teste-fallback.txt).
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
only_a7a run-fallback.sh
LABEL=${1:-trixie-pkg-prev}
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-fallback"; mkdir -p "$OUT"; SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }
# shellcheck disable=SC2086
read -r ENTRY KREL < <(ssh $SSH_OPTS "$BOARD_USER@$BOARD_HOST" "awk -v l=$LABEL '/^label /{n++; cur=\$2} cur==l && \$1==\"linux\" {k=\$2; sub(\"/Image\$\", \"\", k); sub(\".*/\", \"\", k); print n, k; exit}' /boot/extlinux/extlinux.conf") \
    || { echo "ERROR: cannot read the menu (board on the safe kernel?)" >&2; exit 1; }
[ -n "${KREL:-}" ] || { echo "ERROR: no entry '$LABEL'" >&2; exit 1; }
echo "==> logs in $OUT (entry $ENTRY = $LABEL, $KREL)"
{
    if CON boot --entry "$ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot.txt"; then
        got=$(CON exec --log "$SER" --timeout 60 -- "uname -r" | tr -d '\r' | tail -1)
        st=$(CON exec --log "$SER" --timeout 60 -- "systemctl is-system-running" | tr -d '\r' | tail -1)
        echo "running=$got system=$st"
        [ "$got" = "$KREL" ] && echo "RESULT fallback_boot PASS $LABEL boots $KREL ($st)" \
            || echo "RESULT fallback_boot FAIL $LABEL: want $KREL, got '$got'"
    else
        echo "RESULT fallback_boot FAIL $LABEL did not boot: $(tail -1 "$OUT/boot.txt")"
    fi
} | tee "$OUT/teste-fallback.txt"
CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt" \
    || echo "WARNING: board did not return to the safe kernel"
