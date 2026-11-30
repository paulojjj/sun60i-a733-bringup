#!/usr/bin/env python3
"""Campanha da issue #10: a placa chega ao BOOT0 dependendo do estado antes do corte?

  boot0-campanha.py --n-linux 10 --n-uboot 10 --log logs/x.log --csv logs/x.csv

Estados antes do corte de energia:
  linux  = Linux rodando há >= --linux-secs (shell de root na serial)
  uboot  = parada no prompt "=>" do U-Boot (autoboot interrompido)
  mudo   = a partida anterior não chegou ao BOOT0
Cada tentativa: off, espera POWER_OFF_SECONDS, on; procura "HELLO! BOOT0" por --boot0-secs.
Usa lab/power.sh (tomada) e a serial de lab/lab.conf.
"""
import argparse
import csv
import os
import re
import subprocess
import sys
import time

import serial

LAB = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, LAB)
from console import load_conf  # noqa: E402


class Ser:
    def __init__(self, dev, baud, log):
        self.s = serial.Serial(dev, int(baud), timeout=0.1)
        self.log = open(log, "ab")
        self.buf = b""

    def pump(self):
        d = self.s.read(4096)
        if d:
            self.log.write(d)
            self.log.flush()
            self.buf = (self.buf + d)[-400000:]
        return d

    def wait(self, rx, secs, spam=None):
        pat = re.compile(rx)
        end = time.time() + secs
        while time.time() < end:
            self.pump()
            if pat.search(self.buf):
                return True
            if spam:
                self.s.write(spam)
        return False

    def note(self, msg):
        self.log.write(f"\n### campanha {time.strftime('%H:%M:%S')}: {msg}\n".encode())
        self.log.flush()


def power(arg):
    subprocess.run([os.path.join(LAB, "power.sh"), arg], check=True, stdout=subprocess.DEVNULL)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--n-linux", type=int, default=10)
    ap.add_argument("--n-uboot", type=int, default=10)
    ap.add_argument("--linux-secs", type=int, default=60)
    ap.add_argument("--boot0-secs", type=int, default=20)
    ap.add_argument("--break-off", action="store_true",
                    help="TX da serial em nível baixo (break) enquanto a placa está sem energia")
    ap.add_argument("--log", required=True)
    ap.add_argument("--csv", required=True)
    a = ap.parse_args()
    conf = load_conf()
    off_s = float(conf.get("POWER_OFF_SECONDS", 5))
    ser = Ser(conf["SERIAL_DEV"], conf.get("SERIAL_BAUD", 115200), a.log)

    # alvos em alternância: linux, uboot, linux, uboot...
    plan = []
    for i in range(max(a.n_linux, a.n_uboot)):
        if i < a.n_linux:
            plan.append("linux")
        if i < a.n_uboot:
            plan.append("uboot")

    fresh = not os.path.exists(a.csv)
    out = open(a.csv, "a", newline="")
    w = csv.writer(out)
    if fresh:
        w.writerow(["n", "hora", "estado_antes", "boot0", "lixo_bytes", "axp_onoff", "axp_charge", "break_off"])

    state = "desconhecido"  # estado real da placa antes do próximo corte
    n = 0
    queue = list(plan)
    while queue:
        target = queue[0]
        n += 1
        ser.note(f"tentativa {n}: estado_antes={state} alvo={target}")
        if a.break_off:
            ser.s.break_condition = True
        power("off")
        time.sleep(off_s)
        if a.break_off:
            ser.s.break_condition = False
            time.sleep(0.2)
        ser.buf = b""
        power("on")
        ok = ser.wait(rb"HELLO! BOOT0", a.boot0_secs)
        pre = ser.buf.split(b"HELLO! BOOT0")[0] if ok else ser.buf
        junk = len(pre.strip(b"\r\n .\x00"))
        axp_on = axp_ch = ""
        if ok:
            if ser.wait(rb"\[AXP8191\] charge status: [^\r\n]*", 15):
                m1 = re.search(rb"onoff status: ([^\r\n]*)", ser.buf)
                m2 = re.search(rb"charge status: ([^\r\n]*)", ser.buf)
                axp_on = m1.group(1).decode(errors="replace").strip() if m1 else ""
                axp_ch = m2.group(1).decode(errors="replace").strip() if m2 else ""
        w.writerow([n, time.strftime("%H:%M:%S"), state, "sim" if ok else "nao", junk, axp_on, axp_ch, int(a.break_off)])
        out.flush()
        print(f"{n:3d} antes={state:12s} boot0={'sim' if ok else 'NAO'} lixo={junk} axp=[{axp_on}]", flush=True)

        if not ok:
            state = "mudo"
            continue  # o próximo ciclo é um teste a partir do estado mudo
        queue.pop(0)
        if target == "uboot":
            ser.wait(rb"U-Boot 20\d\d", 15)
            got = ser.wait(rb"Hit any key", 60, spam=b"\x03")
            for _ in range(30):
                ser.s.write(b"\x03")
                time.sleep(0.05)
                ser.pump()
            ser.s.write(b"\r")
            got = got and ser.wait(rb"\n=> ?$", 10)
            state = "uboot" if got else "falhou-uboot"
            time.sleep(10)
        else:
            got = ser.wait(rb"root@radxa-cubie-a7a:~# ?$", 240)
            state = "linux" if got else "falhou-linux"
            if got:
                time.sleep(a.linux_secs)
    # termina deixando a placa no Linux seguro
    ser.note("fim da campanha; deixando a placa no Linux")
    for _ in range(3):
        power("off")
        time.sleep(off_s)
        ser.buf = b""
        power("on")
        if ser.wait(rb"HELLO! BOOT0", a.boot0_secs):
            ser.wait(rb"root@radxa-cubie-a7a:~# ?$", 240)
            break
    print("FIM", flush=True)


if __name__ == "__main__":
    main()
