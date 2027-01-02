#!/usr/bin/env bash
# Atualiza à mão o runner self-hosted da VM Alpine (registrado com --disableupdate).
# Uso: lab/runner-update.sh [vX.Y.Z]   (sem argumento: última versão)
# Mantém a troca do node glibc pelo /usr/bin/node do Alpine (achado 0003, Passo 3.4).
# Run it as yourself: gh and sudo are yours. The runner has its own Linux user, and the files must stay
# with it, so the owner of DIR is the one that unpacks them.
set -euo pipefail
DIR=${RUNNER_DIR:-/home/runner/actions-runner}
OWNER=$(sudo stat -Lc %U "$DIR")
V=${1:-$(gh api repos/actions/runner/releases/latest --jq .tag_name)}
F="actions-runner-linux-x64-${V#v}.tar.gz"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "==> Baixando $F"
gh release download "$V" -R actions/runner -p "$F" -D "$TMP"
want=$(gh api "repos/actions/runner/releases/tags/$V" --jq ".assets[] | select(.name==\"$F\") | .digest" | sed 's/^sha256://')
got=$(sha256sum "$TMP/$F" | cut -d' ' -f1)
[ -n "$want" ] && [ "$want" = "$got" ] || { echo "ERRO: SHA-256 não confere ($got != $want)"; exit 1; }
echo "    SHA-256 ok: $got"

echo "==> Parando o serviço"
sudo rc-service actions-runner stop
echo "==> Extraindo sobre $DIR (preserva .runner, .credentials, .env e _work)"
# OWNER cannot read TMP, so the archive goes in through stdin.
sudo -u "$OWNER" tar -C "$DIR" -xzf - < "$TMP/$F"

echo "==> Node nativo do Alpine nos externals"
sudo -u "$OWNER" bash -s -- "$DIR" <<'EOF'
set -euo pipefail
for d in "$1"/externals/node*; do
    [ -e "$d/bin/node" ] || continue
    [ -L "$d/bin/node" ] && continue
    mv "$d/bin/node" "$d/bin/node.glibc"
    ln -s /usr/bin/node "$d/bin/node"
    echo "    $(basename "$d") -> /usr/bin/node"
done
EOF

echo "==> Subindo"
sudo rc-service actions-runner start
sleep 10
sudo tail -3 /var/log/actions-runner.log
