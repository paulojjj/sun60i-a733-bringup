#!/usr/bin/env python3
"""Controle da placa pela serial.

  console.py boot --entry N [--power "cmd"] --log arq     escolhe a entrada do extlinux e espera o boot
  console.py exec --log arq [--timeout s] -- comando...   roda um comando no shell da serial

Configuração lida de lab/lab.conf (LAB_BOARD=a7z: lab/lab-a7z.conf). Requer python3-serial (pyserial).
"""
import argparse
import os
import re
import shlex
import subprocess
import sys
import termios
import time

try:
    import serial  # pyserial
except ImportError:
    sys.exit("ERRO: instale python3-serial (pyserial)")

LAB = os.path.dirname(os.path.abspath(__file__))
# What a port raises when its USB adapter goes away (SerialException is an OSError)
PORT_ERRORS = (OSError, termios.error)


def load_conf():
    # Same rule as lab/board.sh (#232): never fall back to another board's file.
    board = os.environ.get("LAB_BOARD") or "a7a"
    names = {"a7a": "lab.conf", "a7z": "lab-a7z.conf"}
    if board not in names:
        sys.exit(f"ERROR: unknown LAB_BOARD '{board}' (a7a or a7z)")
    conf = {}
    path = os.path.join(LAB, names[board])
    if not os.path.isfile(path):
        sys.exit(f"ERROR: LAB_BOARD={board} needs {path}")
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            val = val.split(" #", 1)[0].strip()
            try:
                val = shlex.split(val)[0] if val else ""
            except ValueError:
                pass
            conf[key.strip()] = val
    return conf


class Console:
    def __init__(self, dev, baud, log_path):
        self.port = serial.Serial(dev, int(baud), timeout=0.2)
        self.log = open(log_path, "ab")
        self.buf = b""
        self.brk = False
        self.drops = 0

    def set_break(self, on):
        """Hold TX low (True) or release it. Remembered, so that _reopen() applies it again."""
        self.brk = on
        self.port.break_condition = on

    def _reopen(self):
        """The A7Z's CH340 drops off the USB bus and comes back when the plug switches (finding 0003)."""
        self.note("serial adapter dropped; reopening")
        self.drops += 1
        try:
            self.port.close()
        except PORT_ERRORS:
            pass
        for _ in range(60):
            time.sleep(0.25)
            try:
                self.port.open()
                self.port.break_condition = self.brk
                return
            except PORT_ERRORS:
                if self.port.is_open:
                    self.port.close()
        self.note("serial adapter gone")
        sys.exit("ERROR: serial adapter gone. Do not cut the power without it (issue #10).")

    def _pump(self):
        try:
            data = self.port.read(4096)
        except PORT_ERRORS:
            self._reopen()
            data = b""
        if data:
            self.log.write(data)
            self.log.flush()
            self.buf += data
            self.buf = self.buf[-65536:]
        return data

    def expect(self, regex, timeout):
        pat = re.compile(regex.encode(), re.M)
        end = time.time() + timeout
        while time.time() < end:
            self._pump()
            m = pat.search(self.buf)
            if m:
                self.buf = self.buf[m.end():]
                return m
        return None

    def send(self, text):
        self.port.write(text.encode())
        self.port.flush()

    def note(self, msg):
        self.log.write(f"\n[lab {time.strftime('%H:%M:%S')}] {msg}\n".encode())
        self.log.flush()


def power_cycle(con, power_cmd, conf):
    """Religa a placa com o TX da serial em nível baixo (break) enquanto ela está sem energia.

    Com o TX ocioso em 3,3 V, o adaptador alimenta parte da placa pelo pino RX e ela não
    reinicia direito: 0 de 9 BOOT0 depois de rodar Linux sem break, 5 de 5 com break (issue #10).
    Com POWER_OFF_CMD/POWER_ON_CMD no lab.conf, o ciclo é feito aqui; senão roda power_cmd.
    """
    con.note("power cycle (plug)")   # counted by grep in the evidence of every run (#206)
    off, on = conf.get("POWER_OFF_CMD"), conf.get("POWER_ON_CMD")
    if not (off and on):
        subprocess.run(power_cmd, shell=True, check=True)
        return
    env = dict(os.environ, LAB=LAB)
    con.set_break(True)   # an error here stops before the cut
    drops = con.drops
    try:
        subprocess.run(off, shell=True, check=True, env=env, stdout=subprocess.DEVNULL)
        end = time.time() + float(conf.get("POWER_OFF_SECONDS", 5))
        while time.time() < end:
            con._pump()   # notices a dropped adapter and sets the break again
    finally:
        # Whatever happened to the adapter, never leave the board without power.
        try:
            con.set_break(False)
        except PORT_ERRORS:
            con.drops += 1
        time.sleep(0.2)
        subprocess.run(on, shell=True, check=True, env=env, stdout=subprocess.DEVNULL)
        if con.drops != drops:
            con.note("WARNING: adapter dropped during the cut, TX not held low all the time")
            print("WARNING: serial adapter dropped during the cut; TX was not held low all the time (issue #10)",
                  file=sys.stderr)


def cmd_boot(args, conf):
    con = Console(conf["SERIAL_DEV"], conf.get("SERIAL_BAUD", 115200), args.log)
    con.note(f"boot entrada={args.entry}")
    seen = None   # what BOOT0_REGEX matched; it may already be the U-Boot banner
    if args.send:
        # Warm reboot / poweroff campaign (#43): the command goes to the running shell on this same
        # serial session, so the 5 s extlinux menu cannot be missed between two sessions.
        con.buf = b""
        con.send(args.send + "\r")
        con.note(f"enviado: {args.send}")
        if args.send_wait and not con.expect(args.send_wait, int(args.send_timeout)):
            con.note(f"FALHA: '{args.send_wait}' não apareceu em {args.send_timeout} s")
            print(f"FALHA: '{args.send_wait}' não apareceu depois de '{args.send}'")
            return 5
        if not args.power:
            seen = con.expect(conf.get("BOOT0_REGEX", r"HELLO! BOOT0"), int(args.send_timeout))
        if not args.power and not seen:
            # Warm reboot without BOOT0 = the #10 failure mode on a reboot (counted by the caller).
            con.note("FALHA: BOOT0 não apareceu depois do reboot")
            print("FALHA: sem BOOT0 depois do reboot (issue #10)")
            return 2
    if args.power:
        # Em ~1 de cada 4 partidas a placa não chega ao BOOT0 (serial muda); outro ciclo resolve.
        # Ver docs/achados/0003-m0-lab.md.
        tries = int(conf.get("BOOT0_RETRIES", 3))
        for i in range(1, tries + 1):
            con.buf = b""
            power_cycle(con, args.power, conf)
            seen = con.expect(conf.get("BOOT0_REGEX", r"HELLO! BOOT0"), int(conf.get("BOOT0_TIMEOUT", 20)))
            if seen:
                break
            con.note(f"BOOT0 não apareceu (tentativa {i}/{tries}); religando")
        else:
            con.note("FALHA: BOOT0 não apareceu em nenhuma tentativa")
            print("FALHA: placa não iniciou (sem BOOT0 na serial)")
            return 2
    if args.uboot:
        # Stop autoboot (bootdelay=0) with Ctrl-C, only after the U-Boot banner so BOOT0 is not
        # disturbed (finding 0003, lab/uboot.py), then run commands that last for this boot only
        # (e.g. "setenv boot_targets mmc0; boot": no USB init in U-Boot). Nothing is saved.
        banner = seen and b"U-Boot 20" in seen.group(0)
        if not banner and not con.expect(r"U-Boot 20\d\d", 120):
            con.note("FALHA: banner do U-Boot não apareceu"); print("FALHA: sem banner do U-Boot"); return 6
        end = time.time() + 60
        while time.time() < end and not con.expect(r"Hit any key", 0.05):
            con.send("\x03")
        for _ in range(40):
            con.send("\x03"); time.sleep(0.05)
        con.buf = b""
        con.send("\r")
        if not con.expect(r"\r?\n[A-Za-z0-9_-]*\s?[#>=]+ ?$", 10):
            con.note("FALHA: sem prompt do U-Boot"); print("FALHA: sem prompt do U-Boot"); return 6
        con.send(args.uboot + "\r")
        con.note(f"U-Boot: {args.uboot}")
    # The vendor U-Boot tries usb0 before mmc0 (boot_targets, finding 0003) and its EHCI scan of the
    # USB 2 hub disks sometimes times out ~38 times (~95 s, and over 240 s in a CI run, 2026-12-09) before the menu: wait longer.
    if not con.expect(r"Enter choice:", int(conf.get("MENU_TIMEOUT", 600))):
        con.note("FALHA: menu do extlinux não apareceu")
        print("FALHA: menu do extlinux não apareceu (ver serial.log)")
        return 3
    con.send(f"{args.entry}\r")
    # The login/prompt must come from THIS boot: wait for U-Boot's "Starting kernel" (the safe BSP
    # kernel runs with loglevel=4 and prints no banner) or the kernel banner first, so text left in
    # the buffer (or a stray match before Linux starts) cannot end the wait early (#159).
    t0 = time.time()
    if not con.expect(r"Starting kernel|Linux version ", 120):
        con.note("FALHA: o kernel não iniciou (sem 'Starting kernel'/'Linux version')")
        print("FALHA: o kernel não iniciou (sem 'Linux version' na serial)")
        return 4
    left = max(30, int(conf.get("BOOT_TIMEOUT", 240)) - int(time.time() - t0))
    ok = con.expect(conf.get("BOOT_OK_REGEX", r"login:"), left)
    if not ok:
        con.note("FALHA: boot não chegou ao shell/login")
        print("FALHA: boot não chegou ao shell/login no tempo limite")
        return 4
    con.note("boot OK")
    print("OK")
    return 0


def cmd_exec(args, conf):
    con = Console(conf["SERIAL_DEV"], conf.get("SERIAL_BAUD", 115200), args.log)
    cmd = " ".join(args.command)
    tag = f"__A733_{int(time.time())}__"
    con.note(f"exec: {cmd}")
    con.buf = b""
    con.send(f"echo {tag}BEGIN; {cmd}; echo {tag}RC=$?\r")
    if args.reset_entry:
        # A command that resets the board (watchdog test, #206): if BOOT0 shows up before the end
        # marker, pick this extlinux entry in the menu instead of letting the default (the vendor
        # kernel) boot, so the run never has to leave from the vendor kernel (#10).
        boot0 = conf.get("BOOT0_REGEX", r"HELLO! BOOT0")
        m = con.expect(rf"{tag}RC=(\d+)|{boot0}", args.timeout)
        if m and m.group(1) is None:
            con.note(f"reset during exec: picking entry {args.reset_entry}")
            if not con.expect(r"Enter choice:", int(conf.get("MENU_TIMEOUT", 600))):
                print("FALHA: menu do extlinux não apareceu depois do reset", file=sys.stderr)
                return 3
            con.send(f"{args.reset_entry}\r")
            if not con.expect(conf.get("BOOT_OK_REGEX", r"login:"), int(conf.get("BOOT_TIMEOUT", 240))):
                print("FALHA: boot depois do reset não chegou ao login", file=sys.stderr)
                return 4
            con.note("boot OK after reset")
            return 125
    else:
        m = con.expect(rf"{tag}RC=(\d+)", args.timeout)
    if not m:
        print("FALHA: comando não terminou no tempo limite", file=sys.stderr)
        return 124
    # A saída fica no log; extrai o trecho entre os marcadores.
    with open(args.log, "rb") as fh:
        text = fh.read().decode(errors="replace")
    start = text.rfind(f"{tag}BEGIN\r")
    start = text.rfind(f"{tag}BEGIN") if start < 0 else start
    seg = text[start:].split("\n", 1)[1] if start >= 0 else ""
    seg = seg.split(f"{tag}RC=")[0]
    sys.stdout.write(seg.replace("\r", ""))
    return int(m.group(1))


def cmd_power(args, conf):
    if not (conf.get("POWER_OFF_CMD") and conf.get("POWER_ON_CMD")):
        print("ERROR: POWER_OFF_CMD/POWER_ON_CMD not set", file=sys.stderr)
        return 2
    power_cycle(Console(conf["SERIAL_DEV"], conf.get("SERIAL_BAUD", 115200), args.log), None, conf)
    return 0


def cmd_escuta(args, conf):
    """Só grava o RX da serial, com o TX preso em break (nível baixo), até o tempo limite ou até
    existir o arquivo --parar. Serve para testar a placa sem o TX do adaptador em 3,3 V no pino
    (issue #21: suspeita de injeção de corrente no trilho de 3,3 V do Wi-Fi). Solta o break ao sair."""
    con = Console(conf["SERIAL_DEV"], conf.get("SERIAL_BAUD", 115200), args.log)
    con.note(f"escuta: TX em break por até {args.timeout}s")
    con.set_break(True)
    end = time.time() + args.timeout
    try:
        while time.time() < end and not (args.parar and os.path.exists(args.parar)):
            con._pump()
    finally:
        try:
            con.set_break(False)
        except PORT_ERRORS:
            pass
        con.note("escuta: break solto")
    return 0


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("boot")
    b.add_argument("--entry", required=True)
    b.add_argument("--power")
    b.add_argument("--log", required=True)
    b.add_argument("--send", help="command sent to the running shell first (e.g. 'systemctl reboot')")
    b.add_argument("--send-wait", help="regex to wait for after --send (e.g. 'reboot: Power down')")
    b.add_argument("--send-timeout", type=int, default=120)
    b.add_argument("--uboot", help="stop autoboot with Ctrl-C and run these U-Boot commands (this boot only)")
    e = sub.add_parser("exec")
    e.add_argument("--log", required=True)
    e.add_argument("--timeout", type=int, default=120)
    e.add_argument("--reset-entry", help="if the board resets during the command, boot this extlinux entry (exit 125)")
    e.add_argument("command", nargs=argparse.REMAINDER)
    c = sub.add_parser("power", help="power cycle with TX held low; needs POWER_OFF_CMD and POWER_ON_CMD")
    c.add_argument("--log", required=True)
    w = sub.add_parser("escuta")
    w.add_argument("--log", required=True)
    w.add_argument("--timeout", type=int, default=1200)
    w.add_argument("--parar")
    args = p.parse_args()
    if args.cmd == "exec" and args.command and args.command[0] == "--":
        args.command = args.command[1:]
    conf = load_conf()
    return {"boot": cmd_boot, "exec": cmd_exec, "escuta": cmd_escuta, "power": cmd_power}[args.cmd](args, conf)


if __name__ == "__main__":
    sys.exit(main())
