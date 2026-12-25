#!/usr/bin/env python3
"""Serial da placa (LAB_BOARD, padrão a7a) no U-Boot do BSP (achado 0003). Usado por lab/boot-manual.sh.

  uboot.py interrupt LOG [--timeout s]   espera a placa ligar, para o autoboot com Ctrl-C, roda printenv
  uboot.py cmd LOG [--timeout s] -- "c1" "c2" ...   manda comandos no prompt do U-Boot
  uboot.py watch LOG --until REGEX [--timeout s]    só grava, até REGEX ou timeout
"""
import argparse
import re
import sys
import time

import serial

from console import load_conf

PROMPT = re.compile(rb"\r?\n([A-Za-z0-9_-]*\s?[#>=]+) ?$")


class Port:
    def __init__(self, log):
        conf = load_conf()
        self.s = serial.Serial(conf["SERIAL_DEV"], int(conf.get("SERIAL_BAUD", 115200)), timeout=0.05)
        self.log = open(log, "ab")
        self.buf = b""

    def pump(self):
        d = self.s.read(4096)
        if d:
            self.log.write(d)
            self.log.flush()
            self.buf = (self.buf + d)[-200000:]
            sys.stdout.buffer.write(d)
            sys.stdout.flush()
        return d

    def wait(self, rx, timeout, spam=None):
        pat = re.compile(rx) if isinstance(rx, bytes) else rx
        end = time.time() + timeout
        while time.time() < end:
            self.pump()
            if pat.search(self.buf):
                return True
            if spam:
                self.s.write(spam)
        return False

    def prompt(self, timeout=10):
        end = time.time() + timeout
        while time.time() < end:
            self.pump()
            if PROMPT.search(self.buf):
                return True
        return False

    def note(self, msg):
        self.log.write(f"\n### uboot.py {time.strftime('%H:%M:%S')}: {msg}\n".encode())
        self.log.flush()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=["interrupt", "cmd", "watch"])
    ap.add_argument("log")
    ap.add_argument("--timeout", type=float, default=300)
    ap.add_argument("--until", default=None)
    ap.add_argument("cmds", nargs="*")
    a = ap.parse_args()
    p = Port(a.log)

    if a.mode == "interrupt":
        p.note("esperando o banner do U-Boot")
        if not p.wait(rb"U-Boot 20\d\d", a.timeout):
            print("\nFALHA: U-Boot não apareceu"); return 2
        p.note("banner visto; mandando Ctrl-C")
        # só começa a mandar Ctrl-C depois do banner, para não interferir no BOOT0
        if not p.wait(rb"Hit any key", 60, spam=b"\x03"):
            print("\nFALHA: não vi 'Hit any key'"); return 3
        p.buf = b""
        for _ in range(40):
            p.s.write(b"\x03"); time.sleep(0.05); p.pump()
        p.s.write(b"\r")
        if not p.prompt(10):
            print("\nFALHA: sem prompt do U-Boot (autoboot não parou?)"); return 4
        p.note("prompt obtido")
        p.buf = b""
        p.s.write(b"printenv\r")
        p.prompt(10)
        print("\nOK: prompt do U-Boot")
        return 0

    if a.mode == "cmd":
        for c in a.cmds:
            p.note(f"cmd: {c}")
            p.buf = b""
            p.s.write(c.encode() + b"\r")
            if not p.prompt(a.timeout):
                print(f"\nAVISO: sem prompt depois de: {c}")
                return 5
        print("\nOK")
        return 0

    if a.mode == "watch":
        ok = p.wait(a.until.encode(), a.timeout)
        print("\nMATCH" if ok else "\nTIMEOUT")
        return 0 if ok else 6


if __name__ == "__main__":
    sys.exit(main())
