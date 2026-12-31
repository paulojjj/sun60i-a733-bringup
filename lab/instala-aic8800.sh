#!/usr/bin/env bash
# Instala na placa (kernel SEGURO, com rede) os .deb do aic8800 (firmware + usb-dkms) de um diretório.
# O DKMS compila o módulo na placa. Os módulos continuam bloqueados no kernel seguro (entrada 1).
# Uso: instala-aic8800.sh <dir-com-debs>
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
DIR=${1:?uso: instala-aic8800.sh <dir-com-debs>}
T="$BOARD_USER@$BOARD_HOST"
check_board "$T" || exit 1
# shellcheck disable=SC2086
ssh ${SSH_OPTS:-} "$T" "rm -rf /root/aic-debs && mkdir -p /root/aic-debs"
# shellcheck disable=SC2086
scp ${SSH_OPTS:-} "$DIR"/aic8800-firmware_*.deb "$DIR"/aic8800-usb-dkms_*.deb "$T:/root/aic-debs/"
# shellcheck disable=SC2086
ssh ${SSH_OPTS:-} "$T" 'set -e; dpkg -i /root/aic-debs/*.deb 2>&1 | grep -v "^\(Preparing\|Unpacking\|Selecting\)" | tail -25
  dkms status | grep -i aic
  modinfo /lib/modules/$(uname -r)/updates/dkms/aic8800_fdrv_usb.ko* | grep -E "^(version|srcversion|filename)"
  dpkg -l | grep -i aic8800 | cut -c1-100; sync'
