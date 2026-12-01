#!/usr/bin/env bash
# Ciclo completo de teste: instala, inicia o kernel de teste pela serial, roda os testes,
# volta ao kernel seguro e gera logs/<data>-<sha>/ com resultado.json.
#
# Uso: run.sh [--boots N] <artefatos> [teste ...]     (testes em lab/testes/<nome>.sh; padrão: boot)
# PER_BOOT="boot link": também roda esses testes a cada boot (campanha de N boots, issue #20).
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab.conf.example
source "$LAB/lab.conf"
source "$LAB/vigia.sh"

BOOTS=1
PER_BOOT=${PER_BOOT:-}   # tests run after EVERY boot (e.g. "boot link") → teste-<t>-bNN.txt
if [ "${1:-}" = "--boots" ]; then BOOTS=$2; shift 2; fi
ART=${1:?uso: run.sh [--boots N] <artefatos> [teste ...]}; shift
TESTS=("$@"); [ ${#TESTS[@]} -gt 0 ] || TESTS=(boot)

SHA=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["repo_sha"][:12])' "$ART/manifest.json")
KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-$SHA"
mkdir -p "$OUT"; cp "$ART/manifest.json" "$OUT/"
SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }

echo "==> logs em $OUT"
"$LAB/deploy.sh" "$ART" > "$OUT/deploy.txt" 2>&1 || { echo "FALHA no deploy (placa no kernel seguro?)"; cat "$OUT/deploy.txt"; exit 1; }

BOOT_OK=0
for i in $(seq 1 "$BOOTS"); do
    echo "==> boot $i/$BOOTS no kernel de teste"
    if CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-$i.txt"; then
        if CON exec --log "$SER" -- uname -r | grep -q "$KREL"; then
            BOOT_OK=$((BOOT_OK + 1)); echo "    OK"
            for t in $PER_BOOT; do
                CON exec --log "$SER" --timeout 120 -- "EXPECT_KREL=$KREL sh /root/a733-testes/$t.sh" \
                    > "$OUT/teste-$t-b$(printf %02d "$i").txt" 2>&1
                grep -hE '^RESULT .* FAIL|^METRIC (dmesg_errors|link_up_s)' "$OUT/teste-$t-b$(printf %02d "$i").txt" | sed 's/^/    /'
            done
        else
            echo "    FALHA: uname -r não é $KREL" | tee -a "$OUT/boot-$i.txt"
        fi
    else
        echo "    FALHA: $(cat "$OUT/boot-$i.txt")"
    fi
done

if [ "$BOOT_OK" -gt 0 ]; then
    CON exec --log "$SER" --timeout 60 -- dmesg > "$OUT/dmesg.txt" || true
    for t in "${TESTS[@]}"; do
        echo "==> teste $t"
        F="$OUT/teste-$t.txt"; n=2   # o mesmo teste repetido não sobrescreve o anterior
        while [ -e "$F" ]; do F="$OUT/teste-$t-$n.txt"; n=$((n + 1)); done
        vigiado "$SER" python3 "$LAB/console.py" exec --log "$SER" --timeout 600 -- \
            "(while sleep 20; do echo BATIMENTO \$(cut -d' ' -f1 /proc/uptime); done) & B=\$!; IPERF_SERVER=$IPERF_SERVER IPERF_SECONDS=$IPERF_SECONDS EXPECT_KREL=$KREL sh /root/a733-testes/$t.sh; kill \$B" \
            > "$F" 2>&1
        [ $? -eq 99 ] && { echo "RESULT placa_travou FAIL (vigia)" | tee -a "$F"; break; }
        grep -E '^(RESULT|METRIC) ' "$F" || echo "    (sem linhas RESULT)"
    done
fi

echo "==> voltando ao kernel seguro"
SAFE="FALHA"
if CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt"; then SAFE="OK"; fi

python3 "$LAB/summarize.py" "$OUT" "$BOOTS" "$BOOT_OK" "$SAFE" > "$OUT/resultado.json"
cat "$OUT/resultado.json"
[ "$SAFE" = "OK" ] || { echo "ATENÇÃO: placa não voltou ao kernel seguro — needs-human"; exit 3; }
