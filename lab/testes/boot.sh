#!/bin/sh
# Roda NA PLACA. Checagens básicas do boot. Saída: linhas RESULT/METRIC.
r() { echo "RESULT $1 $2 ${3:-}"; }

KREL=$(uname -r)
if [ -n "${EXPECT_KREL:-}" ] && [ "$KREL" = "$EXPECT_KREL" ]; then r kernel PASS "$KREL"; else r kernel FAIL "$KREL"; fi

CPUS=$(grep -c ^processor /proc/cpuinfo)
echo "METRIC cpus $CPUS"
[ "$CPUS" -eq 8 ] && r cpus PASS 8 || r cpus FAIL "$CPUS"

MEM=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
echo "METRIC mem_total $MEM MiB"

if grep -q " / " /proc/mounts; then r rootfs PASS; else r rootfs FAIL; fi

ERRS=$(dmesg --level=err,crit,alert,emerg 2>/dev/null | wc -l)
echo "METRIC dmesg_errors $ERRS"
dmesg --level=err,crit,alert,emerg 2>/dev/null | head -n 30 | sed 's/^/DMESG_ERR /'

# Known error lines unrelated to the board bring-up under test (issue #20; ruling by the manager).
# Each entry cites its source. NEVER add GMAC/stmmac/dwmac/eth/PHY-of-the-GMAC lines here.
#  - usb 1-1.2 / 1-1-port2: USB 3 SSD with a bad contact on J4 hub port 2 (findings 0009, 0012)
#  - aic_load_fw, aicwf usb_err, ieee80211 regulatory banner: AIC8800 Wi-Fi driver (findings 0008, 0012)
#  - SERDES-COMBOPHY -517: LAB Armbian combo PHY probe deferral (findings 0011, 0012)
#  - rtc-hym8563 hctosys unable to read: no RTC battery on the lab board, the HYM8563 loses the
#    time on every power cut (#106; docs/limitations.md, DOD-RTC-01)
KNOWN='usb 1-1\.2|usb 1-1-port2|aic_load_fw|aicwf_usb|ieee80211 phy[0-9]+: *$|^ *\*+ *$|PERMISSIVE CUSTOM REGULATORY|SERDES-COMBOPHY\] parse_dt failed ret=-517|rtc-hym8563 [0-9]+-0051: hctosys: unable to read the hardware clock'
UNK=$(dmesg --level=err,crit,alert,emerg 2>/dev/null | grep -vE "$KNOWN" | grep -cE '.')
echo "METRIC dmesg_errors_unknown $UNK"
dmesg --level=err,crit,alert,emerg 2>/dev/null | grep -vE "$KNOWN" | head -n 20 | sed 's/^/DMESG_UNKNOWN /'
[ "$UNK" -eq 0 ] && r dmesg_unknown PASS || r dmesg_unknown FAIL "$UNK"

for z in /sys/class/thermal/thermal_zone*/temp; do
    [ -r "$z" ] && echo "METRIC temp_$(basename "$(dirname "$z")") $(( $(cat "$z") / 1000 )) C"
done
# DWC3 host reset time (#155): ms from "xHCI Host Controller" to "hcc params" for xhci-hcd.1.
# The BSP takes 0.26 ms; mainline with the LAB combo PHY 135-222 ms, and 1 boot in 129 timed out.
dmesg | awk 'function ts() { match($0, /[0-9]+\.[0-9]+/); return substr($0, RSTART, RLENGTH) }
    /xhci-hcd\.1\.auto: xHCI Host Controller/ && t0 == "" { t0 = ts() }
    /xhci-hcd\.1\.auto: hcc params/ && t0 != "" && !d { d = 1; printf "METRIC xhci1_hcrst_ms %.1f\n", (ts() - t0) * 1000 }
    /xhci-hcd\.1\.auto: can.t setup/ { print "METRIC xhci1_hcrst_ms timeout" }'
exit 0
