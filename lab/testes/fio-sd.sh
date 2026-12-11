#!/bin/sh
# Runs ON THE BOARD. microSD (root card) storage test, DOD-STOR-01 (#55): fio sequential and random
# writes WITH verify (each job writes, then reads back and checks crc32c in the same job), plus
# sequential/random reads for throughput, repeated until FIO_SECONDS; 0 verify errors, 0 new mmc
# errors. Settings (env or /root/a733-testes/fio-sd.conf): FIO_SECONDS (3600),
# FIO_DIR (/var/tmp/a733-fio), FIO_SIZE (1G, sequential), FIO_RAND_SIZE (256M),
# FIO_ERR_RE (dmesg device pattern, default 'mmc[0-9]'; e.g. 'sd [0-9:]+|usb|xhci|uas' for a
# USB disk, DOD-USB-02), FIO_ERR_NAME (result name, default mmc_errors). Needs fio.
D=$(dirname "$0"); [ -f "$D/fio-sd.conf" ] && . "$D/fio-sd.conf"
DUR=${FIO_SECONDS:-3600}; DIR=${FIO_DIR:-/var/tmp/a733-fio}
SIZE=${FIO_SIZE:-1G}; RSIZE=${FIO_RAND_SIZE:-256M}
r() { echo "RESULT $1 $2 ${3:-}"; }
command -v fio >/dev/null || { r fio_installed FAIL "apt install fio"; exit 1; }
mkdir -p "$DIR" || { r fio_dir FAIL "$DIR"; exit 1; }
ERR_RE=${FIO_ERR_RE:-mmc[0-9]}; ERR_NAME=${FIO_ERR_NAME:-mmc_errors}
mmcerr() { dmesg | grep -E "$ERR_RE" | grep -ciE 'error|timeout|crc|retry'; }
# fio terse v3: $5 = error, $7 = read KiB/s, $48 = write KiB/s.
job() {  # name rw bs size [extra fio args...] -> prints "<error> <read MiB/s> <write MiB/s>"
    n=$1 rw=$2 bs=$3 sz=$4; shift 4
    fio --name="$n" --filename="$DIR/$n.dat" --rw="$rw" --bs="$bs" --size="$sz" --ioengine=psync \
        --direct=1 --output-format=terse --terse-version=3 "$@" 2>/tmp/fio-$n.err \
        | awk -F';' '/^3;/ {print $5, int($7 / 1024), int($48 / 1024)}' | tail -n1
}
echo "== fio on $(findmnt -no SOURCE,FSTYPE --target "$DIR"), ${DUR}s, $(uname -r)"
M0=$(mmcerr); END=$(( $(cut -d. -f1 /proc/uptime) + DUR )); c=0; bad=0
min_sw=99999; min_rw=99999; min_sr=99999; min_rr=99999
while [ "$(cut -d. -f1 /proc/uptime)" -lt "$END" ]; do
    c=$((c + 1))
    # job prints "<error> <read MiB/s> <write MiB/s>": split it on purpose.
    # shellcheck disable=SC2046
    set -- $(job seq write 1M "$SIZE" --verify=crc32c --verify_fatal=1); e1=${1:-1}; sw=${3:-0}
    # shellcheck disable=SC2046
    set -- $(job seq read 1M "$SIZE" --readonly); sr=${2:-0}
    # shellcheck disable=SC2046
    set -- $(job rnd randwrite 4k "$RSIZE" --verify=crc32c --verify_fatal=1); e2=${1:-1}; rw=${3:-0}
    # shellcheck disable=SC2046
    set -- $(job rnd randread 4k "$RSIZE" --readonly --runtime=60 --time_based); rr=${2:-0}
    [ "$e1" = 0 ] || { bad=$((bad + 1)); echo "FIO_FAIL cycle $c seq=$e1 $(tail -n3 /tmp/fio-seq.err | tr '\n' ' ')"; }
    [ "$e2" = 0 ] || { bad=$((bad + 1)); echo "FIO_FAIL cycle $c rnd=$e2 $(tail -n3 /tmp/fio-rnd.err | tr '\n' ' ')"; }
    [ "$sw" -lt "$min_sw" ] && min_sw=$sw; [ "$sr" -lt "$min_sr" ] && min_sr=$sr
    [ "$rw" -lt "$min_rw" ] && min_rw=$rw; [ "$rr" -lt "$min_rr" ] && min_rr=$rr
    echo "CYCLE $c up=$(cut -d' ' -f1 /proc/uptime) seq_w=$sw seq_r=$sr rand_w=$rw rand_r=$rr MiB/s err=$e1/$e2"
done
rm -f "$DIR/seq.dat" "$DIR/rnd.dat"
M1=$(mmcerr)
echo "METRIC cycles $c"
echo "METRIC fio_seq_write_min $min_sw MiB/s"; echo "METRIC fio_seq_read_min $min_sr MiB/s"
echo "METRIC fio_rand4k_write_min $min_rw MiB/s"; echo "METRIC fio_rand4k_read_min $min_rr MiB/s"
[ "$c" -gt 0 ] && [ "$bad" -eq 0 ] && r fio_verify PASS "$c cycles" || r fio_verify FAIL "$bad error(s) in $c cycles"
[ "$M1" = "$M0" ] && r "$ERR_NAME" PASS || r "$ERR_NAME" FAIL "$((M1 - M0)) new"
