#!/usr/bin/env bash
# Ciclo completo de teste: instala, inicia o kernel de teste pela serial, roda os testes,
# volta ao kernel seguro e gera logs/<data>-<sha>/ com resultado.json.
#
# Uso: run.sh [--boots N] [--profile P] <artefatos> [teste ...]   (testes em lab/testes/<nome>.sh; padrão: boot)
# --profile P: sources lab/profiles/P.conf (default tests, entry by label, DoD map; #54).
# PER_BOOT="boot link": também roda esses testes a cada boot (campanha de N boots, issue #20).
set -uo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lab.conf.example
source "$LAB/lab.conf"
source "$LAB/vigia.sh"

BOOTS=1
PER_BOOT=${PER_BOOT:-}   # tests run after EVERY boot (e.g. "boot link") → teste-<t>-bNN.txt
PROFILE=""; PROFILE_TESTS=""; SKIP_KERNEL_DEPLOY=0; TEST_ENTRY_LABEL=""; DOD_MAP=""
while [ $# -gt 0 ]; do
    case $1 in
        --boots) BOOTS=$2; shift 2 ;;
        --profile) PROFILE=$2; shift 2 ;;
        *) break ;;
    esac
done
if [ -n "$PROFILE" ]; then
    [ -f "$LAB/profiles/$PROFILE.conf" ] || { echo "ERROR: no profile lab/profiles/$PROFILE.conf" >&2; exit 1; }
    # shellcheck source=profiles/trixie.conf
    source "$LAB/profiles/$PROFILE.conf"
fi
ART=${1:?uso: run.sh [--boots N] [--profile P] <artefatos> [teste ...]}; shift
TESTS=("$@")
# shellcheck disable=SC2206
[ ${#TESTS[@]} -gt 0 ] || TESTS=(${PROFILE_TESTS:-boot})
RUN_START=$(date +%s)

SHA=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["repo_sha"][:12])' "$ART/manifest.json")
KREL=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kernelrelease"])' "$ART/manifest.json")
OUT="$LAB/../logs/$(date +%Y%m%d-%H%M%S)-$SHA"
mkdir -p "$OUT"; cp "$ART/manifest.json" "$OUT/"
# The lab scripts' own commit (the kernel's is in manifest.json): tests can change without a new kernel.
{ git -C "$LAB/.." rev-parse HEAD; git -C "$LAB/.." status --porcelain -- lab | sed 's/^/dirty: /'; } > "$OUT/lab-sha.txt" 2>&1
SER="$OUT/serial.log"
CON() { python3 "$LAB/console.py" "$@"; }

echo "==> logs em $OUT"
if [ "$SKIP_KERNEL_DEPLOY" = 1 ]; then
    # Kernel installed as a package (#53): copy only the test scripts, through the safe kernel.
    # shellcheck disable=SC2086
    { ssh $SSH_OPTS "$BOARD_USER@$BOARD_HOST" 'mkdir -p /root/a733-testes' &&
      scp $SSH_OPTS "$LAB"/testes/*.sh "$BOARD_USER@$BOARD_HOST:/root/a733-testes/" &&
      # the next step power-cycles the board: flush, or the copy is lost (it was, 07/12)
      ssh $SSH_OPTS "$BOARD_USER@$BOARD_HOST" sync; } > "$OUT/deploy.txt" 2>&1 \
        || { echo "FALHA ao copiar os testes (placa no kernel seguro?)"; cat "$OUT/deploy.txt"; exit 1; }
else
    "$LAB/deploy.sh" "$ART" > "$OUT/deploy.txt" 2>&1 || { echo "FALHA no deploy (placa no kernel seguro?)"; cat "$OUT/deploy.txt"; exit 1; }
fi
if [ -n "$TEST_ENTRY_LABEL" ]; then
    # The menu number of a label (1-based, as console.py types it), read on the safe kernel.
    # shellcheck disable=SC2086
    TEST_ENTRY=$(ssh $SSH_OPTS "$BOARD_USER@$BOARD_HOST" \
        "awk '/^label /{n++} \$0==\"label $TEST_ENTRY_LABEL\"{print n; exit}' /boot/extlinux/extlinux.conf")
    [ -n "$TEST_ENTRY" ] || { echo "ERROR: no entry 'label $TEST_ENTRY_LABEL' in extlinux.conf" >&2; exit 1; }
    echo "==> entrada $TEST_ENTRY_LABEL = $TEST_ENTRY" | tee -a "$OUT/deploy.txt"
fi

# Build identity (#86): the same kernelrelease can be an older build (07/12: entry 9 booted the
# kernel of 01/12). uname -v ("#N SMP PREEMPT <date>") of the artifacts' Image must match too.
KVER=$(strings "$ART/Image" 2>/dev/null | grep -m1 -E '^#[0-9]+ SMP' || true)
[ -n "$KVER" ] || echo "    WARNING: no '#N SMP' string in $ART/Image: build identity not checked"
BOOT_OK=0
for i in $(seq 1 "$BOOTS"); do
    echo "==> boot $i/$BOOTS no kernel de teste"
    if CON boot --entry "$TEST_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/boot-$i.txt"; then
        # The login match can come before the shell is ready (#159): retry an empty answer.
        for _try in 1 2 3; do
            GOT=$(CON exec --log "$SER" -- uname -rv | tr -d '\r')
            echo "$GOT" | grep -qF "$KREL" && break
            sleep 20
        done
        if echo "$GOT" | grep -qF "$KREL" && { [ -z "$KVER" ] || echo "$GOT" | grep -qF "$KVER"; }; then
            BOOT_OK=$((BOOT_OK + 1)); echo "    OK"
            for t in $PER_BOOT; do
                CON exec --log "$SER" --timeout 120 -- "dmesg -n 4; EXPECT_KREL=$KREL sh /root/a733-testes/$t.sh" \
                    > "$OUT/teste-$t-b$(printf %02d "$i").txt" 2>&1
                grep -hE '^RESULT .* FAIL|^METRIC (dmesg_errors|link_up_s)' "$OUT/teste-$t-b$(printf %02d "$i").txt" | sed 's/^/    /'
            done
        else
            echo "    FALHA: kernel is not the artifacts' one (want $KREL $KVER, got: $(echo "$GOT" | tail -n 1))" | tee -a "$OUT/boot-$i.txt"
        fi
    else
        echo "    FALHA: $(cat "$OUT/boot-$i.txt")"
    fi
done

if [ "$BOOT_OK" -gt 0 ]; then
    CON exec --log "$SER" --timeout 60 -- dmesg > "$OUT/dmesg.txt" || true
    if [ "$SKIP_KERNEL_DEPLOY" = 1 ]; then
        # Packaged kernel (#53): the manifest installed on the board must be the artifacts' one.
        CON exec --log "$SER" --timeout 30 -- "cat /usr/share/doc/linux-image-$KREL/manifest.json" \
            > "$OUT/manifest-board.txt" 2>&1 || true
        # The Wi-Fi/BT module package installed with it (patches-lab level, #141 review).
        CON exec --log "$SER" --timeout 30 -- "cat /usr/share/doc/aic8800-usb-modules-$KREL/info.txt" \
            > "$OUT/aic8800-board.txt" 2>&1 || true
        python3 - "$ART/manifest.json" "$OUT/manifest-board.txt" > "$OUT/teste-manifest.txt" <<'PY'
import json, re, sys
want = json.load(open(sys.argv[1]))
text = open(sys.argv[2], errors="replace").read()
m = re.search(r"\{.*\}", text, re.S)
try:
    got = json.loads(m.group(0)) if m else {}
except ValueError:
    got = {}
keys = ("repo_sha", "kernel_head", "kernelrelease", "built_at")
diff = [k for k in keys if want.get(k) != got.get(k)]
print("RESULT manifest_match %s %s" % ("FAIL" if diff else "PASS", ("differs: " + " ".join(diff)) if diff else want.get("repo_sha", "")[:12]))
PY
        grep '^RESULT' "$OUT/teste-manifest.txt" | sed 's/^/    /'
    fi
    for t in "${TESTS[@]}"; do
        echo "==> teste $t"
        F="$OUT/teste-$t.txt"; n=2   # o mesmo teste repetido não sobrescreve o anterior
        while [ -e "$F" ]; do F="$OUT/teste-$t-$n.txt"; n=$((n + 1)); done
        # memtester of ~7 GB x3 takes ~540 s on the BSP kernel and more on mainline: own limit.
        TO=${TEST_TIMEOUT:-600}; [ "$t" = memtester ] && TO=${MEMT_TIMEOUT:-1800}
        POS=$(wc -c < "$SER")
        vigiado "$SER" python3 "$LAB/console.py" exec --log "$SER" --timeout "$TO" -- \
            "dmesg -n 4; (while sleep 20; do echo BATIMENTO \$(cut -d' ' -f1 /proc/uptime); done) & B=\$!; IPERF_SERVER=$IPERF_SERVER IPERF_SECONDS=$IPERF_SECONDS EXPECT_KREL=$KREL sh /root/a733-testes/$t.sh; kill \$B" \
            > "$F" 2>&1
        [ $? -eq 99 ] && { echo "RESULT placa_travou FAIL (vigia)" | tee -a "$F"; break; }
        # console.py keeps the output only when the command ends; a test that resets the board
        # (watchdog) ends without it: take its RESULT lines from the serial log instead.
        if ! grep -q '^RESULT ' "$F"; then
            tail -c +"$((POS + 1))" "$SER" | tr -d '\r' | grep -a '^RESULT ' >> "$F"
            if [ "$t" = watchdog ]; then
                W=$(tail -c +"$((POS + 1))" "$SER" | tr -d '\r' | awk '/WDT armado timeout=/{split($0,a,"=");T=a[2]} /^WDT sem_alimentar=/{split($0,a,"=");s=a[2]} /BOOT0 is starting/{if(s!=""){print T, s; exit}}')
                [ -n "$W" ] && echo "RESULT watchdog_reset PASS timeout=${W% *} s, last mark ${W#* } s" >> "$F"
            fi
        fi
        # Wi-Fi throughput floor (#193, finding 0031): the client has to run on the VM (lab firewall).
        if [ "$t" = wifi-link ] && grep -q '^RESULT wifi_ipv4 PASS' "$F"; then
            SSH_OPTS="$SSH_OPTS" "$LAB/wifi-iperf.sh" "${TEST_BOARD_HOST:-$BOARD_HOST}" >> "$F" 2>&1
        fi
        grep -E '^(RESULT|METRIC) ' "$F" || echo "    (sem linhas RESULT)"
    done
fi

echo "==> voltando ao kernel seguro"
SAFE="FALHA"
if CON boot --entry "$SAFE_ENTRY" --power "$LAB/power.sh cycle" --log "$SER" > "$OUT/volta-seguro.txt"; then SAFE="OK"; fi

DURATION_S=$(( $(date +%s) - RUN_START )) PROFILE="$PROFILE" DOD_MAP="$DOD_MAP" \
    python3 "$LAB/summarize.py" "$OUT" "$BOOTS" "$BOOT_OK" "$SAFE" > "$OUT/resultado.json"
cat "$OUT/resultado.json"
[ "$SAFE" = "OK" ] || { echo "ATENÇÃO: placa não voltou ao kernel seguro — needs-human"; exit 3; }
