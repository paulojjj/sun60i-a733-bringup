#!/usr/bin/env bash
# Checagem rápida dos scripts do lab antes de uma rodada na placa (memória "testar-script-antes").
# - sintaxe: bash -n (VM), sh -n (testes que rodam na placa com sh), py_compile (Python);
# - armadilhas do BusyBox nos scripts que rodam NA VM (lab/*.sh): opções que ele não tem;
# - pipelines de espera: ensaio local do padrão "tail -F | while read";
# - shellcheck, se estiver instalado (apk add shellcheck).
# Uso: lab/checa.sh   → sai com 1 se achar problema.
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd); cd "$LAB" || exit 1
ERR=0; falha() { echo "ERRO: $*"; ERR=1; }

for f in *.sh; do bash -n "$f" 2>&1 | sed "s/^/  /" | grep . && falha "sintaxe bash: $f"; done
for f in testes/*.sh; do sh -n "$f" 2>&1 | sed "s/^/  /" | grep . && falha "sintaxe sh: $f"; done
for f in *.py; do python3 -m py_compile "$f" 2>&1 | grep . && falha "python: $f"; done

# Opções que o BusyBox da VM não aceita (os scripts de lab/*.sh rodam aqui; testes/ roda na placa,
# que tem GNU). Comentários são ignorados.
declare -A RUIM=(
    ['--line-buffered']='grep do BusyBox não tem; use tail -F | while read'
    ['pgrep -d']='pgrep do BusyBox não tem -d'
    ['ps -p']='ps do BusyBox não tem -p'
    ['ps -o pid,etime']='ps do BusyBox não tem etime'
    ['stdbuf ']='stdbuf não existe na VM (só na placa)'
    ['sed -u']='sed do BusyBox não tem -u'
)
for f in *.sh; do
    [ "$f" = checa.sh ] && continue
    for k in "${!RUIM[@]}"; do
        grep -n -F -- "$k" "$f" | grep -v -E '^[0-9]+:\s*#' | while IFS= read -r l; do
            echo "ERRO: $f:${l%%:*}: '$k' — ${RUIM[$k]}"; done
    done
done | tee /tmp/checa.$$ ; [ -s /tmp/checa.$$ ] && ERR=1; rm -f /tmp/checa.$$

# pgrep -f em laço de espera casa com a própria linha de comando de quem chama
for f in *.sh; do
    [ "$f" = checa.sh ] && continue
    grep -n -E 'while +pgrep -f|until +! *pgrep -f' "$f" | while IFS= read -r l; do
        echo "AVISO: $f:${l%%:*}: pgrep -f em laço pode casar consigo mesmo"; done
done

# ensaio local do padrão de espera usado nos runners (iperf)
T=$(mktemp -d); : > "$T/log"
( tail -n0 -F "$T/log" 2>/dev/null | while read -r tag a b; do [ "$tag" = IPERF_SERVIDOR ] || continue
    echo "$a $b" > "$T/ok"; break; done ) & P=$!
sleep 1; echo "x" >> "$T/log"; echo "IPERF_SERVIDOR 1.2.3.4 30" >> "$T/log"; sleep 1
[ "$(cat "$T/ok" 2>/dev/null)" = "1.2.3.4 30" ] || falha "padrão tail -F | while read não funcionou aqui"
kill $P 2>/dev/null; pkill -P $P 2>/dev/null; rm -rf "$T"

if command -v shellcheck >/dev/null; then
    shellcheck -S error *.sh testes/*.sh || ERR=1
else
    echo "(shellcheck ausente: apk add shellcheck)"
fi
[ $ERR -eq 0 ] && echo "checa: OK" || echo "checa: PROBLEMAS acima"
exit $ERR
