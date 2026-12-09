#!/bin/sh
# Runs ON THE BOARD (trixie, packaged release kernel). DOD-WIFI-02: why Wi-Fi RX on r7 is lower
# than on rc1 (finding 0011 E1). One boot, one association, several 2 x T s iperf rounds that each
# change ONE runtime knob (A-B-...-A: the first setting is repeated at the end to catch RF drift).
# Usage (VM): ENTRY=11 IPERF_SECONDS=45 lab/run-seguro.sh wifi-perf 1500
# Needs the multi-round IPERF_SERVIDOR reader in run-seguro.sh (4th field = round label).
# Credentials: /root/a733-testes/wifi-perf.conf (WIFI_SSID, WIFI_PSK); the password is never printed.
D=/root/a733-testes; T=${IPERF_SECONDS:-45}
[ -f $D/wifi-perf.conf ] && . $D/wifi-perf.conf
[ -n "${WIFI_SSID:-}" ] || { echo "RESULT wifi_perf FAIL no credentials"; exit 0; }
W=wlan0; POL=/sys/devices/system/cpu/cpufreq
# A profile named like the SSID that exists before the test is the image's (trixie): keep it and
# just bring it up; only a profile this test creates is deleted at the end (#152).
PERFIL_DA_IMAGEM=0
nmcli -t -f NAME con show 2>/dev/null | grep -qx "$WIFI_SSID" && PERFIL_DA_IMAGEM=1
limpa_perfil() { [ "$PERFIL_DA_IMAGEM" = 1 ] && return 0
    nmcli -t -f NAME con show 2>/dev/null | grep -qx "$WIFI_SSID" && nmcli con delete id "$WIFI_SSID" >/dev/null 2>&1; }

echo "== state as booted"
uname -r
for p in $POL/policy*; do [ -d "$p" ] && echo "$(basename "$p") cpus=$(cat "$p"/related_cpus) gov=$(cat "$p"/scaling_governor) cur=$(cat "$p"/scaling_cur_freq) min=$(cat "$p"/scaling_min_freq) max=$(cat "$p"/scaling_max_freq)"; done
grep -h . /sys/class/thermal/thermal_zone*/temp 2>/dev/null | tr '\n' ' '; echo "(mC)"
lsusb -t 2>/dev/null
lsmod | grep -E '^(aic|bluetooth|btusb)' ; rfkill list 2>/dev/null; systemctl is-active bluetooth NetworkManager 2>&1 | tr '\n' ' '; echo
for f in /sys/module/aic8800_fdrv/parameters/*; do printf '%s=%s ' "$(basename "$f")" "$(cat "$f" 2>/dev/null)"; done; echo
dpkg-query -W -f='${Package} ${Version}\n' 'aic8800*' 2>/dev/null
md5sum /lib/firmware/aic8800_fw/USB/aic8800D80/*.bin 2>/dev/null | head -5
grep -rh -i powersave /etc/NetworkManager/ /usr/lib/NetworkManager/conf.d/ 2>/dev/null
IRQ=$(awk -F: '/xhci/ {gsub(/ /,"",$1); print $1; exit}' /proc/interrupts)
echo "xhci irq=$IRQ affinity=$(cat /proc/irq/"$IRQ"/smp_affinity_list 2>/dev/null) effective=$(cat /proc/irq/"$IRQ"/effective_affinity_list 2>/dev/null)"

echo "== connect"
for _ in $(seq 1 60); do [ -e /sys/class/net/$W ] && break; sleep 1; done  # udev loads the driver
[ -e /sys/class/net/$W ] || { echo "RESULT wlan_iface FAIL"; exit 0; }
if [ "$PERFIL_DA_IMAGEM" = 1 ]; then nmcli -w 40 con up id "$WIFI_SSID" ifname "$W" 2>&1 | tail -1
else nmcli -w 40 dev wifi connect "$WIFI_SSID" password "$WIFI_PSK" ifname "$W" 2>&1 | sed 's/password.*//'; fi
for _ in $(seq 1 40); do IP=$(ip -4 -o addr show "$W" | awk '{print $4}' | cut -d/ -f1); [ -n "$IP" ] && break; sleep 1; done
GW=$(ip route show dev "$W" | awk '/default/ {print $3; exit}')
[ -n "$IP" ] || { echo "RESULT conexao FAIL"; limpa_perfil; exit 0; }
iw dev "$W" link | grep -E 'Connected|freq|signal|bitrate'
iw dev "$W" get power_save; nmcli -g 802-11-wireless.powersave con show "$WIFI_SSID" 2>/dev/null
ip rule add from "$IP" lookup 91 2>/dev/null; ip route replace default via "$GW" dev "$W" table 91
iperf3 -s -B "$IP" -D --logfile /tmp/iperf3.$$.log

snap() {  # $1 = file prefix
    grep '^cpu[0-9]' /proc/stat > "/tmp/$1.stat"
    awk -v i="$IRQ" -F'[: ]+' '$2 == i {s=0; for (k=3; k<=NF; k++) if ($k ~ /^[0-9]+$/) s+=$k; print s}' /proc/interrupts > "/tmp/$1.irq"
    for p in $POL/policy*; do cat "$p"/stats/time_in_state 2>/dev/null | sed "s|^|$(basename "$p") |"; done > "/tmp/$1.tis"
    iw dev "$W" station dump | grep -E 'rx packets|tx retries|tx failed|rx drop misc' | tr -d '\t' > "/tmp/$1.sta"
}
rodada() {  # $1 = label: both iperf directions run from the VM while this waits
    echo "== round $1 ($(cut -d' ' -f1 /proc/uptime) s)"
    for p in $POL/policy*; do printf '%s gov=%s cur=%s  ' "$(basename "$p")" "$(cat "$p"/scaling_governor)" "$(cat "$p"/scaling_cur_freq)"; done; echo
    echo "power_save: $(iw dev "$W" get power_save 2>&1)  xhci affinity: $(cat /proc/irq/"$IRQ"/smp_affinity_list 2>/dev/null)"
    snap a; echo "IPERF_SERVIDOR $IP $T $1"
    # sample the frequency while the VM drives traffic (first half = board RX, second half = board TX)
    n=0; while [ $n -lt $((2 * T + 15)) ]; do
        sleep 5; n=$((n + 5))
        printf 'F t=%s' $n; for p in $POL/policy*; do printf ' %s' "$(cat "$p"/scaling_cur_freq)"; done; echo
    done
    snap b
    echo "IRQ_DELTA $1 xhci=$(( $(cat /tmp/b.irq) - $(cat /tmp/a.irq) ))"
    awk 'NR==FNR {for(k=2;k<=8;k++) a[$1,k]=$k; next}
         {tot=0; for(k=2;k<=8;k++) {d[k]=$k-a[$1,k]; tot+=d[k]}
          if (tot>0) printf " %s busy=%d%% sirq=%d%% irq=%d%%", $1, 100*(tot-d[5]-d[6])/tot, 100*d[8]/tot, 100*d[7]/tot}
         END {print ""}' /tmp/a.stat /tmp/b.stat | sed "s/^/CPU $1/"
    awk 'NR==FNR {a[$1" "$2]=$3; next} {d=$3-a[$1" "$2]; if (d>0) printf " %s@%dMHz=%ds", $1, $2/1000, d/100} END {print ""}' /tmp/a.tis /tmp/b.tis | sed "s/^/TIS $1/"
    paste /tmp/a.sta /tmp/b.sta | sed "s/^/STA $1 /"
    iw dev "$W" link | grep -E 'freq|signal|bitrate' | tr -d '\t' | tr '\n' ' ' | sed "s/^/LINK $1 /"; echo
    grep -h . /sys/class/thermal/thermal_zone*/temp 2>/dev/null | tr '\n' ' ' | sed "s/^/TEMP $1 /"; echo
}
gov() { for p in $POL/policy*; do echo "$1" > "$p"/scaling_governor; done; }

G0=$(cat $POL/policy0/scaling_governor 2>/dev/null); PS0=$(iw dev "$W" get power_save | awk '{print $NF}')
rodada base                                           # as booted (ondemand, NM power save, BT on)
gov performance; rodada perf                          # 1: CPU clock (decision 0016 DVFS)
iw dev "$W" set power_save off; rodada perf_ps0       # 2: Wi-Fi power save
rfkill block bluetooth 2>/dev/null; rodada perf_ps0_nobt   # 3: BT/Wi-Fi coexistence
echo 7 > /proc/irq/"$IRQ"/smp_affinity_list 2>/dev/null; rodada perf_ps0_nobt_irq7  # 4: xhci IRQ on an A76
echo 0-7 > /proc/irq/"$IRQ"/smp_affinity_list 2>/dev/null
rfkill unblock bluetooth 2>/dev/null; iw dev "$W" set power_save "${PS0:-on}"; gov "${G0:-ondemand}"
rodada base_again                                     # repeat of the first setting: RF/AP drift check
pkill -x iperf3; tail -3 /tmp/iperf3.$$.log | cut -c1-100
ip rule del from "$IP" lookup 91 2>/dev/null; ip route flush table 91 2>/dev/null
dmesg | tail -n 20 | grep -iE 'aic|rwnx|usb|xhci|thermal' ; limpa_perfil
echo "RESULT wifi_perf DONE"
