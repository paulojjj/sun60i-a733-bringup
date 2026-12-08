#!/bin/sh
# Runs ON THE BOARD. Thermal sensor (THS) check, issue #25 / decision 0010. Works on the BSP and
# on mainline, so both kernels can be compared.
# 1) thermal zones and hwmon; 2) THS registers and eFuse calibration words (read-only /dev/mem);
# 3) THS interrupt: /proc/interrupts count plus a scan of the GIC distributor pending bits
#    (a level interrupt that nobody acks stays pending, which reveals the real THS line);
# 4) sensor mapping: load the A76 cores (cpu6-7), cool down, load the A55 cores (cpu0-5),
#    sampling every zone each 5 s. LOAD_S (default 60) and COOL_S (default 60) set the phases.
LOAD_S=${LOAD_S:-60}
COOL_S=${COOL_S:-60}
echo "== uname"; uname -r
echo "== zones"
for z in /sys/class/thermal/thermal_zone*; do
	[ -e "$z/temp" ] || continue
	echo "$(basename "$z") type=$(cat "$z/type") temp=$(cat "$z/temp" 2>&1)"
done
echo "== hwmon"
for h in /sys/class/hwmon/hwmon*; do echo "$(basename "$h") $(cat "$h/name") $(cat "$h"/temp1_input 2>/dev/null)"; done
# DOD-THERM-01: the user-facing reading (lm-sensors) and consistency at idle. BSP reference at idle:
# ~58-59 C on all five sensors, mainline ~55 C (finding 0010); the sensors share one die, so at idle
# they must agree within a few degrees and sit in a plausible range.
echo "== sensors"
if command -v sensors >/dev/null; then
	sensors 2>&1 | head -40
	ns=$(sensors 2>/dev/null | grep -cE '^temp1: +[+-][0-9.]+')
	[ "$ns" -ge 5 ] && echo "RESULT ths_sensors PASS ($ns readings)" || echo "RESULT ths_sensors FAIL ($ns readings)"
else
	echo "RESULT ths_sensors FAIL (lm-sensors not installed)"
fi
lo=999; hi=-999
# THS zones only: the BSP adds a board "skin_zone" (another sensor, ~33 C) next to its THS zones.
for z in /sys/class/thermal/thermal_zone*; do
	case $(cat "$z/type") in *thermal*) ;; *) continue ;; esac
	c=$(( $(cat "$z/temp") / 1000 )); [ $c -lt $lo ] && lo=$c; [ $c -gt $hi ] && hi=$c
done
echo "METRIC ths_idle_min $lo C"; echo "METRIC ths_idle_max $hi C"
[ $lo -ge 20 ] && [ $hi -le 75 ] && [ $((hi - lo)) -le 8 ] \
	&& echo "RESULT ths_consistent PASS ${lo}-${hi} C at idle (BSP idle ~58-59 C, finding 0010)" \
	|| echo "RESULT ths_consistent FAIL ${lo}-${hi} C at idle (want 20-75 C, spread <= 8 C)"
echo "== dmesg"
dmesg | grep -i -E 'ths|thermal|sid|efuse|2522000|3006000' | grep -v -i 'firmware'
echo "== interrupts"
grep -i -E 'ths' /proc/interrupts
echo "== nvmem"
for n in /sys/bus/nvmem/devices/*; do
	[ -e "$n/nvmem" ] || continue
	echo "$(basename "$n"): $(od -A x -t x4 -j 0x40 -N 16 "$n/nvmem" 2>&1 | head -1)"
done
python3 -I -u - 2>&1 <<'PY'
import mmap, os, traceback
fd = os.open("/dev/mem", os.O_RDONLY | os.O_SYNC)
def rd(base, size):
    m = mmap.mmap(fd, size, mmap.MAP_SHARED, mmap.PROT_READ, offset=base)
    return memoryview(m).cast("I")
# eFuse words read the same way as the BSP (SID base 0x3006000 + 0x200 + offset)
sid = rd(0x03006000, 0x1000)
w = [sid[(0x200 + o) // 4] for o in (0x44, 0x48, 0x4c)]
print("EFUSE 0x44=0x%08x 0x48=0x%08x 0x4c=0x%08x" % tuple(w))
v = w[0] | (w[1] << 32) | (w[2] << 64)
print("EFUSE fields(12b): ft_temp=%d s0..s4=%s" % (v & 0xfff, [(v >> (12 * (i + 1))) & 0xfff for i in range(5)]))
# THS registers (only meaningful when its bus clock is on: the driver probed)
ths = rd(0x02522000, 0x1000)
for o in (0x00, 0x04, 0x08, 0x10, 0x20, 0x30, 0xa0, 0xa4, 0xa8):
    print("THS +0x%02x=0x%08x" % (o, ths[o // 4]))
for i in range(5):
    try:
        print("THS data s%d=%d" % (i, ths[(0xc0 + 4 * i) // 4] & 0xfff))
    except Exception:
        traceback.print_exc()
# GICv3 distributor: ISPENDR at +0x200; SPI n = INTID n + 32
try:
    gicd = rd(0x03400000, 0x1000)
except Exception:
    traceback.print_exc()
    raise SystemExit
pend = []
for r in range(1, 32):
    word = gicd[(0x200 + 4 * r) // 4]
    for b in range(32):
        if word >> b & 1:
            pend.append(r * 32 + b - 32)
print("GIC pending SPIs: %s" % pend)
PY
sample() {
	line="$1"
	for z in /sys/class/thermal/thermal_zone*; do
		[ -e "$z/temp" ] && line="$line $(cat "$z/type")=$(cat "$z/temp" 2>/dev/null)"
	done
	echo "$line"
}
phase() { # name seconds cpus(empty = idle)
	pids=""
	if [ -n "$3" ]; then
		for c in $(echo "$3" | tr ',' ' '); do
			taskset -c "$c" sh -c 'while :; do :; done' & pids="$pids $!"
		done
	fi
	t=0
	while [ "$t" -lt "$2" ]; do sample "T $1 t=$t"; sleep 5; t=$((t + 5)); done
	sample "T $1 t=$t"
	[ -n "$pids" ] && kill $pids 2>/dev/null
	wait 2>/dev/null
}
echo "== mapping"
phase idle 15 ""
phase big "$LOAD_S" 6,7
phase cool "$COOL_S" ""
phase little "$LOAD_S" 0,1,2,3,4,5
phase cool2 "$COOL_S" ""
echo "== interrupts after"
grep -i -E 'ths' /proc/interrupts
n=$(ls -d /sys/class/thermal/thermal_zone* 2>/dev/null | wc -l)
if [ "$n" -gt 0 ]; then echo "RESULT ths_zones PASS ($n zones)"; else echo "RESULT ths_zones FAIL"; fi
