#!/bin/sh
# Runs ON THE BOARD for lab/run-powercut.sh (DOD-BOOT-05).
#   fio-cut.sh start : background writer on the root fs. Writes 64 MiB files one after another with
#                      fio (crc32c verify headers, no read-back); after each file ends it syncs and
#                      appends the name to closed.list (synced too). The power cut stops it.
#   fio-cut.sh check : after the next boot. Re-reads every file in closed.list with fio
#                      --verify_only, and checks the root ext4 messages: replay ("recovery") is
#                      expected after a cut and only counted; any EXT4-fs error line fails.
#                      Then clears the directory for the next cycle.
# Settings: CUT_DIR (/var/tmp/a733-cut), CUT_SIZE (64M).
DIR=${CUT_DIR:-/var/tmp/a733-cut}; SIZE=${CUT_SIZE:-64M}
r() { echo "RESULT $1 $2 ${3:-}"; }
job() {  # name [extra fio args...]
    jn=$1; shift
    fio --name="$jn" --filename="$DIR/$jn" --rw=write --bs=128k --size="$SIZE" --ioengine=psync \
        --direct=1 --verify=crc32c --do_verify=0 --output-format=terse "$@" > /dev/null 2>&1
}
case ${1:-} in
start)
    command -v fio > /dev/null || { r fio_installed FAIL "apt install fio"; exit 1; }
    rm -rf "$DIR"; mkdir -p "$DIR"; : > "$DIR/closed.list"; sync
    (
        i=0
        while :; do
            i=$((i + 1)); f=$(printf 'f%04d' "$i")
            job "$f" || break
            sync; echo "$f" >> "$DIR/closed.list"; sync
        done
    ) < /dev/null > /dev/null 2>&1 &
    echo "WRITER started pid $!"
    ;;
check)
    rec=$(dmesg | grep -E 'EXT4-fs \(mmcblk0p[0-9]\)' | grep -ciE 'recovery')
    err=$(dmesg | grep -E 'EXT4-fs' | grep -ciE 'error')
    echo "METRIC ext4_recovery_lines $rec"
    [ "$err" = 0 ] && r ext4_no_errors PASS || { r ext4_no_errors FAIL "$err"; dmesg | grep -E 'EXT4-fs' | grep -iE 'error' | head -n 5; }
    [ -f "$DIR/closed.list" ] || { r fio_closed_verify FAIL "no closed.list"; exit 1; }
    n=0; bad=0
    while read -r f; do
        n=$((n + 1))
        job "$f" --do_verify=1 --verify_only || { bad=$((bad + 1)); echo "VERIFY_BAD $f"; }
    done < "$DIR/closed.list"
    echo "METRIC closed_files $n"
    [ "$n" -gt 0 ] && [ "$bad" = 0 ] && r fio_closed_verify PASS "$n files" \
        || r fio_closed_verify FAIL "$bad bad of $n"
    rm -rf "$DIR"; sync
    ;;
*) echo "usage: fio-cut.sh start|check" >&2; exit 2 ;;
esac
