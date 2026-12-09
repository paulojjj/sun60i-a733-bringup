#!/bin/sh
# Roda NA PLACA, no kernel SEGURO (BSP 5.15), via lab/run-seguro.sh wifi-bsp.
# Carrega o driver AIC8800 USB (fora da árvore) à mão, um módulo por vez, e registra o dmesg de
# cada etapa: o achado 0003 viu corrupção de memória com ele. Sem Bluetooth (aic_btusb fica de fora).
# Credenciais: /root/a733-testes/wifi-bsp.conf (WIFI_SSID, WIFI_PSK), copiado e apagado pelo
# run-seguro.sh. A senha nunca é impressa.
D=/root/a733-testes; T=${IPERF_SECONDS:-30}; SOAK=${WIFI_SOAK:-300}
[ -f $D/wifi-bsp.conf ] && . $D/wifi-bsp.conf; SOAK=${WIFI_SOAK:-$SOAK}
N=$(dmesg | wc -l)
novo() {  # dmesg desde a última chamada; marca oops
    dmesg | tail -n +$((N + 1)) > /tmp/dm.$$; N=$(dmesg | wc -l)
    cat /tmp/dm.$$
    if grep -qE 'Oops|BUG:|Unable to handle|Call trace|KASAN|list_add corruption|kernel BUG' /tmp/dm.$$; then
        echo "RESULT oops_$1 FAIL"; return 1
    fi
}
etapa() { echo "ETAPA $* ($(cut -d' ' -f1 /proc/uptime) s)"; }

etapa 0 estado inicial
uname -r; tr " " "\n" < /proc/cmdline | grep -i blacklist || echo "(cmdline sem blacklist)"
lsusb 2>/dev/null | grep -i -E 'aic|a69c|2604' || lsusb
lsmod | grep -i -E 'aic|cfg80211|mac80211' || echo "(nenhum módulo aic/cfg80211 carregado)"
KO=$(find "/lib/modules/$(uname -r)" "$D/ko-$(uname -r)" -name 'aic_load_fw*.ko*' -o -name 'aic8800_fdrv*.ko*' 2>/dev/null); echo "$KO"  # BSP: *_usb.ko.xz (DKMS); mainline: *.ko; em $D/ko-<versão> o udev não os carrega sozinho
# shellcheck disable=SC2010  # BusyBox
ls /lib/firmware | grep -i aic || echo "(sem firmware aic em /lib/firmware)"
systemctl cat rsetup-aic8800-reset@.service 2>/dev/null | grep -v '^#' | head -20
FW=$(echo "$KO" | grep aic_load_fw); FD=$(echo "$KO" | grep aic8800_fdrv)
[ -n "$FW" ] && [ -n "$FD" ] || { echo "RESULT modulos_presentes FAIL"; exit 0; }
# sem perfil salvo de rodadas anteriores: o NetworkManager se conectaria sozinho (corrida) e a senha
# ficaria gravada na placa
# A NetworkManager profile named like the SSID that exists BEFORE the test belongs to the image (the
# trixie root keeps its Wi-Fi profile, wifi-link.sh depends on it): never delete it. Only a profile
# this test created is removed (the 2026-12-08 campaign lost the trixie profile here).
PERFIL_DA_IMAGEM=0
command -v nmcli >/dev/null && nmcli -t -f NAME con show 2>/dev/null | grep -qx "${WIFI_SSID:-@@}" && PERFIL_DA_IMAGEM=1
limpa_perfil() { [ "$PERFIL_DA_IMAGEM" = 1 ] && return 0
    command -v nmcli >/dev/null && nmcli -t -f NAME con show 2>/dev/null | grep -qx "${WIFI_SSID:-@@}" && nmcli con delete id "$WIFI_SSID" >/dev/null 2>&1; }
novo inicial

for b in wpa_supplicant dhclient udhcpc iw nmcli; do printf '%s=%s ' $b "$(command -v $b || echo -)"; done; echo
if [ "${WIFI_SEM_NM:-0}" = 1 ]; then  # isola o userspace: nada mexe na wlan0 além deste script
    systemctl stop NetworkManager wpa_supplicant 2>&1; echo "NetworkManager parado: $(systemctl is-active NetworkManager)"
fi
WIFI_PARAMS=${WIFI_PARAMS:-}; echo "parâmetros do fdrv: ${WIFI_PARAMS:-(nenhum)}"

etapa 1 cfg80211
modprobe cfg80211; sleep 2; novo cfg80211 || exit 0

etapa 2 aic_load_fw_usb
if lsmod | grep -q "^aic_load_fw "; then echo "aic_load_fw já carregado (udev)"; rc=0; else insmod "$FW"; rc=$?; fi; echo "insmod rc=$rc"; [ $rc -eq 0 ] || { novo load_fw; echo "RESULT load_fw FAIL insmod"; exit 0; }
sleep 15; novo load_fw || exit 0
lsusb | grep -i -E 'aic|a69c' ; echo "RESULT load_fw PASS"

etapa 3 aic8800_fdrv_usb
if lsmod | grep -q "^aic8800_fdrv "; then echo "aic8800_fdrv já carregado (udev)"; rc=0; else insmod "$FD" $WIFI_PARAMS; rc=$?; fi; echo "insmod rc=$rc"; [ $rc -eq 0 ] || { novo fdrv; echo "RESULT fdrv FAIL insmod"; exit 0; }
sleep 15; novo fdrv || exit 0
# shellcheck disable=SC2010
W=$(ls /sys/class/net | grep -E '^wl' | head -1)
[ -n "$W" ] || { echo "RESULT wlan_iface FAIL"; ip -br link; exit 0; }
echo "RESULT wlan_iface PASS $W"
if [ "${WIFI_MODO:-}" = ocioso ]; then  # driver carregado, rádio parado: isola software x operação do rádio
    etapa 4 ocioso ${SOAK}s com "$W" DOWN
    fim=$(( $(cut -d. -f1 /proc/uptime) + SOAK ))
    while [ "$(cut -d. -f1 /proc/uptime)" -lt $fim ]; do sleep 30; novo ocioso || exit 0; done
    echo "RESULT ocioso PASS ${SOAK}s"; ip -br link show "$W"; etapa 8 fim; exit 0
fi
ip link set "$W" up; sleep 3
if [ -n "${WIFI_TXPOWER:-}" ]; then  # mBm (100 = 1 dBm); para separar consumo/RF de TX
    iw dev "$W" set txpower fixed "$WIFI_TXPOWER"; echo "txpower pedido ${WIFI_TXPOWER} mBm rc=$?"
fi
iw dev "$W" info | grep -i txpower
if [ "${WIFI_MODO:-}" = up ]; then  # interface ativa (rádio ligado), sem scan nem conexão
    etapa 4 up ${SOAK}s com "$W" UP, sem scan
    fim=$(( $(cut -d. -f1 /proc/uptime) + SOAK ))
    while [ "$(cut -d. -f1 /proc/uptime)" -lt $fim ]; do sleep 30; novo up || exit 0; done
    echo "RESULT up PASS ${SOAK}s"; ip -br link show "$W"; etapa 8 fim; exit 0
fi

if [ "${WIFI_MODO:-}" = scan ]; then  # só recepção: scans repetidos, sem associar
    etapa 4 scans repetidos ${SOAK}s ${WIFI_SCAN_ARGS:-ativo}
    fim=$(( $(cut -d. -f1 /proc/uptime) + SOAK )); n=0
    while [ "$(cut -d. -f1 /proc/uptime)" -lt $fim ]; do
        iw dev "$W" scan ${WIFI_SCAN_ARGS:-} >/dev/null 2>&1 && n=$((n + 1)); echo "SCANS_OK $n"; sleep ${WIFI_SCAN_PAUSA:-10}; novo scan || exit 0
    done
    echo "RESULT scan_repetido PASS ${SOAK}s scans_ok=$n"; etapa 8 fim; exit 0
fi
etapa 4 scan
for _ in 1 2 3; do iw dev "$W" scan > /tmp/scan.$$ 2>&1 && break; sleep 3; done
echo "redes vistas: $(grep -c '^BSS' /tmp/scan.$$)"
grep -E '^BSS|SSID:|signal:|freq:' /tmp/scan.$$ | head -60
nb=$(grep -c '^BSS' /tmp/scan.$$)
if [ -n "${WIFI_SSID:-}" ]; then
    grep -q "SSID: $WIFI_SSID$" /tmp/scan.$$ && echo "RESULT scan PASS" || echo "RESULT scan FAIL (rede $WIFI_SSID não vista)"
else  # no credentials (e.g. trixie profile): the scan only has to see some network
    [ "$nb" -gt 0 ] && echo "RESULT scan PASS $nb networks (no WIFI_SSID)" || echo "RESULT scan FAIL (no network seen)"
fi
novo scan || exit 0

[ -n "${WIFI_SSID:-}" ] || { echo "sem credenciais: parando no scan"; exit 0; }
etapa 5 conexão
if command -v nmcli >/dev/null && systemctl -q is-active NetworkManager; then
    nmcli -w 40 dev wifi connect "$WIFI_SSID" password "$WIFI_PSK" ifname "$W" 2>&1 | sed 's/password.*//'
else
    wpa_passphrase "$WIFI_SSID" "$WIFI_PSK" | grep -v '#psk' > /tmp/w.$$.conf
    wpa_supplicant -B -i "$W" -c /tmp/w.$$.conf; sleep 10; rm -f /tmp/w.$$.conf
    if command -v dhclient >/dev/null; then dhclient "$W"; elif command -v udhcpc >/dev/null; then udhcpc -i "$W" -n -q
    else echo "AVISO: sem cliente DHCP na imagem (só o NetworkManager); use WIFI_SEM_NM=0"; fi
fi
for _ in $(seq 1 40); do  # até 40 s pelo IP
    IP=$(ip -4 -o addr show "$W" | awk '{print $4}' | cut -d/ -f1); [ -n "$IP" ] && break; sleep 1
done
iw dev "$W" link; ip -br addr show "$W"
GW=$(ip route show dev "$W" | awk '/default/ {print $3; exit}')
[ -n "$IP" ] && echo "RESULT conexao PASS ip=$IP gw=$GW" || { echo "RESULT conexao FAIL"; novo conexao; exit 0; }
novo conexao || { limpa_perfil; exit 0; }

etapa 6 vazão
ping -c 5 -I "$W" "${GW:-1.1.1.1}" | tail -2
v=$(curl -s --interface "$W" --max-time 30 -o /dev/null -w '%{speed_download}' http://deb.debian.org/debian/ls-lR.gz)
echo "METRIC wifi_download_internet $(awk -v v="${v:-0}" 'BEGIN{printf "%d", v*8/1e6}') Mbit/s"
if command -v iperf3 >/dev/null; then
    # firewall: só a VM (10.1.50.0/24) abre conexão para a rede do Wi-Fi. A placa é o servidor e o
    # run-seguro.sh, ao ver a linha IPERF_SERVIDOR, roda o cliente na VM (normal e -R).
    # a placa também está na 10.1.50.0/24 pelo eth0: sem isto ela responde à VM direto pelo cabo,
    # o firewall vê só metade da conexão e a derruba. Resposta do IP do Wi-Fi sai pelo Wi-Fi.
    ip rule add from "$IP" lookup 91 2>/dev/null; ip route replace default via "$GW" dev "$W" table 91
    iperf3 -s -B "$IP" -D --logfile /tmp/iperf3.$$.log
    sleep 1; echo "IPERF_SERVIDOR $IP $T"
    sleep $((2 * T + 20)); pkill -x iperf3; tail -3 /tmp/iperf3.$$.log | cut -c1-100
    ip rule del from "$IP" lookup 91 2>/dev/null; ip route flush table 91 2>/dev/null
fi
novo vazao || { limpa_perfil; exit 0; }

etapa 7 estabilidade ${SOAK}s
fim=$(( $(cut -d. -f1 /proc/uptime) + SOAK ))
while [ "$(cut -d. -f1 /proc/uptime)" -lt $fim ]; do
    curl -s --interface "$W" --max-time 60 -o /dev/null http://deb.debian.org/debian/ls-lR.gz
    sleep 1
done
novo estabilidade && echo "RESULT estabilidade PASS ${SOAK}s"
iw dev "$W" link | grep -E 'signal|bitrate'
etapa 8 fim
limpa_perfil
exit 0
