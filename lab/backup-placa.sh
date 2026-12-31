#!/usr/bin/env bash
# Backup do cartão da placa para a VM (placa no kernel SEGURO, com rede): tar da raiz inteira,
# sem sistemas de arquivos virtuais. Só lê na placa. Restaurar: extrair sobre a raiz do cartão.
# Uso: backup-placa.sh [destino]   (padrão: ~/a733-backup/<data>)
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
DEST=${1:-$HOME/a733-backup/$(date +%Y%m%d-%H%M%S)}
T="$BOARD_USER@$BOARD_HOST"
check_board "$T" || exit 1
mkdir -p "$DEST"
# shellcheck disable=SC2086
ssh ${SSH_OPTS:-} "$T" "lsblk -o NAME,SIZE,FSTYPE,PARTUUID,MOUNTPOINT; df -h /; cat /boot/extlinux/extlinux.conf" > "$DEST/layout.txt"
# shellcheck disable=SC2086
ssh ${SSH_OPTS:-} "$T" "tar -C / --one-file-system --numeric-owner -cpzf - --exclude=./tmp/* --exclude=./var/cache/apt/archives/*.deb . " > "$DEST/raiz.tar.gz"
gzip -t "$DEST/raiz.tar.gz"
( cd "$DEST" && sha256sum raiz.tar.gz > raiz.tar.gz.sha256 )
echo "backup ok: $DEST ($(du -h "$DEST/raiz.tar.gz" | cut -f1))"
