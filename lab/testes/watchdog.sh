#!/bin/sh
# Roda NA PLACA. Teste do watchdog (issue #22, achado 0009). ESTE TESTE RESETA A PLACA DE PROPÓSITO.
# 1) informações do /dev/watchdog0; 2) arma com timeout T, alimenta por 20 s (não pode resetar);
# 3) para de alimentar e marca o tempo no /dev/kmsg a cada 0,5 s. A placa deve resetar ~T s depois:
#    a última marca "WDT sem_alimentar=" na serial (antes do BOOT0) mede o tempo real até o reset.
# Se passar de T+20 s sem reset: desarma (fechamento mágico 'V') e falha.
T=${WDT_TIMEOUT:-10}
echo "== uname"; uname -r
echo "== sysfs"; for f in identity timeout max_timeout min_timeout state bootstatus status; do
	echo "$f=$(cat /sys/class/watchdog/watchdog0/$f 2>/dev/null)"; done
wdctl 2>/dev/null
grep -i -E 'watchdog|wdt' /proc/interrupts
dmesg | grep -i -E 'watchdog|wdt|2050000'
[ -e /dev/watchdog0 ] || { echo "RESULT watchdog FAIL (sem /dev/watchdog0)"; exit 1; }
echo "RESULT watchdog_probe PASS"
# O systemd do Debian usa o watchdog sozinho (RuntimeWatchdogSec): isso já prova que ele é
# alimentado. Para medir o reset, pede ao systemd que o solte (só até o próximo boot).
echo "systemd: $(systemctl show -p RuntimeWatchdogUSec 2>/dev/null)"
rw=$(systemctl show -p RuntimeWatchdogUSec --value 2>/dev/null)
case $rw in ""|0|infinity) echo "RESULT watchdog_systemd FAIL RuntimeWatchdogUSec=${rw:-?}" ;; *) echo "RESULT watchdog_systemd PASS RuntimeWatchdogUSec=$rw" ;; esac
# drop-in em /run (tmpfs): some no próximo boot, não altera o cartão
mkdir -p /run/systemd/system.conf.d
printf '[Manager]\nRuntimeWatchdogSec=0\n' > /run/systemd/system.conf.d/zz-lab-wdt.conf
systemctl daemon-reexec 2>&1; sleep 2
echo "systemd depois: $(systemctl show -p RuntimeWatchdogUSec 2>/dev/null) state=$(cat /sys/class/watchdog/watchdog0/state)"
sync
python3 -I - "$T" <<'PY'
import fcntl, os, struct, sys, time
T = int(sys.argv[1])
WDIOC_SETTIMEOUT, WDIOC_GETTIMEOUT, WDIOC_KEEPALIVE = 0xc0045706, 0x80045707, 0x80045705
k = open("/dev/kmsg", "w")
def marca(txt):
    print(txt, flush=True); k.write(txt + "\n"); k.flush()
fd = os.open("/dev/watchdog0", os.O_WRONLY)
fcntl.ioctl(fd, WDIOC_SETTIMEOUT, struct.pack("i", T))
t = struct.unpack("i", fcntl.ioctl(fd, WDIOC_GETTIMEOUT, struct.pack("i", 0)))[0]
marca("WDT armado timeout=%d" % t)
ini = time.monotonic()
while time.monotonic() - ini < 20:
    fcntl.ioctl(fd, WDIOC_KEEPALIVE, struct.pack("i", 0)); time.sleep(1)
marca("WDT alimentado 20 s sem reset: ok")
print("RESULT watchdog_keepalive PASS", flush=True)
os.sync()
ini = time.monotonic()
while time.monotonic() - ini < t + 20:
    marca("WDT sem_alimentar=%.1f" % (time.monotonic() - ini)); time.sleep(0.5)
os.write(fd, b"V"); os.close(fd)
marca("WDT NÃO resetou em %d s: desarmado" % (t + 20))
print("RESULT watchdog_reset FAIL", flush=True)
PY
