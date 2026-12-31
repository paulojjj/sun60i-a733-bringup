#!/usr/bin/env bash
# Instala o kernel de teste na placa (que deve estar no kernel SEGURO, com rede).
# Escreve só em /boot/teste/, /lib/modules/<versão-de-teste>/ e /root/a733-testes/.
# Uso: deploy.sh <diretório-dos-artefatos>
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
ART=${1:?uso: deploy.sh <artefatos>}

for f in Image manifest.json modules.tar.gz "dtbs/$DTB_NAME"; do
    [ -f "$ART/$f" ] || { echo "ERRO: falta $ART/$f" >&2; exit 1; }
done

KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
case "$KREL" in *a733bringup*) ;; *) echo "ERRO: kernelrelease '$KREL' não parece ser de teste" >&2; exit 1 ;; esac

T="$BOARD_USER@$BOARD_HOST"
# shellcheck disable=SC2086
SSH() { ssh $SSH_OPTS "$T" "$@"; }

check_board "$T" || exit 1
echo "==> Instalando $KREL em $BOARD_HOST"
SSH 'mkdir -p /boot/teste /root/a733-testes && rm -f /boot/teste/*'
# shellcheck disable=SC2086
scp $SSH_OPTS "$ART/Image" "$ART/dtbs/$DTB_NAME" "$ART/manifest.json" "$T:/boot/teste/"
SSH "rm -rf /lib/modules/$KREL"
# shellcheck disable=SC2086
ssh $SSH_OPTS "$T" "tar -C / -xzf -" < "$ART/modules.tar.gz"
SSH "depmod $KREL"
# shellcheck disable=SC2086
scp $SSH_OPTS "$LAB"/testes/*.sh "$T:/root/a733-testes/"
SSH sync
echo "==> Instalado: $KREL"
