# shellcheck shell=bash
# Board selection (#232). Sourced by the lab scripts, with LAB set, instead of lab.conf itself.
#   LAB_BOARD=a7a (default) reads lab/lab.conf; LAB_BOARD=<x> reads lab/lab-<x>.conf.
# console.py (load_conf) follows the same rule. A missing file is an error: never fall back to
# another board's configuration.
export LAB_BOARD=${LAB_BOARD:-a7a}
case $LAB_BOARD in
    a7a) LAB_CONF="$LAB/lab.conf" ;;
    a7z) LAB_CONF="$LAB/lab-$LAB_BOARD.conf" ;;
    *) echo "ERROR: unknown LAB_BOARD '$LAB_BOARD' (a7a or a7z)" >&2; exit 1 ;;
esac
[ -f "$LAB_CONF" ] || { echo "ERROR: LAB_BOARD=$LAB_BOARD needs $LAB_CONF" >&2; exit 1; }
# shellcheck source=lab.conf.example
source "$LAB_CONF"

# check_board user@host: fails unless the host is the selected board. Call it before writing to the
# board. The mainline DT model names the board; the vendor kernel only says "sun60iw2", and there
# the hostname of the Radxa image (radxa-cubie-a7a, radxa-cubie-a7z) is used instead.
check_board() {
    local id model
    # shellcheck disable=SC2086
    id=$(ssh ${SSH_OPTS:-} "$1" 'tr -d "\0" < /proc/device-tree/model; echo; cat /proc/sys/kernel/hostname' < /dev/null) \
        || { echo "ERROR: cannot read the board model on $1" >&2; return 1; }
    model=${id%%$'\n'*}
    case ${model,,} in *"cubie a7"*) id=$model ;; *) id=${id#*$'\n'} ;; esac
    case ${id,,} in
        *cubie[\ -]"$LAB_BOARD"*) return 0 ;;
    esac
    echo "ERROR: $1 is '$id' (model '$model'), not the selected board (LAB_BOARD=$LAB_BOARD)" >&2
    return 1
}

# only_a7a: for scripts and profiles whose partitions, entries or addresses are the A7A's.
only_a7a() {
    [ "$LAB_BOARD" = a7a ] || { echo "ERROR: $1 is for the A7A only (LAB_BOARD=$LAB_BOARD)" >&2; exit 1; }
}
