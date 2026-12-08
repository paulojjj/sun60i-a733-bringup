#!/bin/sh
# Runs ON THE BOARD, read-only (#64). Which ELDO1 (LPDDR5 VDD2L) voltage is in the PMIC.
# The BSP kernel declares eldo1 as 500-1500 mV and never sets it, so on the safe kernel the value
# is the one boot0 left. AXP318W ELDO1 control = 0x3a, bits 4:0, 500 mV + 25 mV/step
# (include/linux/mfd/axp20x.h and the AXP318W regulator patch, patches/0002).
r() { echo "RESULT $1 $2 ${3:-}"; }
uname -r
mount | grep -q debugfs || mount -t debugfs none /sys/kernel/debug 2>/dev/null
for d in /sys/class/regulator/regulator.*; do
    n=$(cat $d/name 2>/dev/null)
    case $n in *eldo1*|*vdd2l*|*lpddr*|*dram*|*09*) echo "regulator $n: $(cat $d/microvolts 2>/dev/null) uV";; esac
done
grep -iE "eldo1|lpddr|vdd2" /sys/kernel/debug/regulator/regulator_summary 2>/dev/null
v=""
for m in /sys/kernel/debug/regmap/*0036*; do
    [ -f "$m/registers" ] || continue
    line=$(grep -E '^0*3a:' "$m/registers"); echo "$m: $line"
    v=${line#*: }
done
if [ -n "$v" ]; then
    mv=$(( 500 + ( 0x$v & 0x1f ) * 25 ))
    echo "METRIC eldo1_reg 0x$v"; echo "METRIC eldo1_mv $mv mV"
    r eldo1_read PASS "${mv} mV (reg 0x3a = 0x$v)"
else
    r eldo1_read FAIL "no regmap debugfs for the PMIC at 0x36"
fi
