#!/usr/bin/env bash
# Reads the A733 chip revision and the pad voltage registers of the selected board, as Chen-Yu Tsai
# asked on the list (#230, finding 0041). Runs on the VM, over SSH. Meant for our
# kernel (not checked; the vendor kernel may not allow /dev/mem).
# It reads /dev/mem. Its only write is bit 15 of VER_REG, needed to read the version, and it puts
# the old value back. Usage: [LAB_BOARD=a7z] a733-rev.sh <user@host>
set -euo pipefail
LAB=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=board.sh
source "$LAB/board.sh"
T=${1:?usage: a733-rev.sh <user@host>}
check_board "$T" || exit 1
# shellcheck disable=SC2086
ssh $SSH_OPTS "$T" 'python3 -' <<'E'
import ctypes, mmap, os
if b"allwinner,sun60i-a733" not in open("/proc/device-tree/compatible", "rb").read():
    raise SystemExit("ERROR: not an A733")
fd = os.open("/dev/mem", os.O_RDWR | os.O_SYNC)
# ctypes makes one aligned 32-bit access; struct on an mmap would go byte by byte.
def reg(a):
    return ctypes.c_uint32.from_buffer(mmap.mmap(fd, 4096, offset=a & ~4095), a & 4095)
def rd(a):
    return reg(a).value
def wr(a, v):
    reg(a).value = v
VER = 0x03000024
old = rd(VER)
wr(VER, old | 1 << 15)
try:
    v = rd(VER)
finally:
    wr(VER, old)
print("VER_REG 0x%08x 0x%08x rev bits [2:0] = %d" % (VER, v, v & 7))
for n, a in (("GPIO_POW_MOD_SEL", 0x02000040), ("GPIO_POW_VAL", 0x02000048),
             ("SGPIO_POW_MOD_SEL", 0x07025340), ("SGPIO_POW_VAL", 0x07025348)):
    print("%-17s 0x%08x 0x%08x" % (n, a, rd(a)))
E
