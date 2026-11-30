#!/usr/bin/env python3
"""Tomada inteligente Tuya, controle LOCAL (sem nuvem), via tinytuya.

  power-tuya.py on|off|status

Credenciais em ~/.config/a733-lab/tuya.json (fora do repo, chmod 600):
  {"id": "<device id>", "ip": "<ip>", "key": "<local_key>", "version": 3.3}
Requer tinytuya (ex.: python3 -m venv ~/venv-tuya && ~/venv-tuya/bin/pip install tinytuya).
"""
import json
import os
import sys
import time

import tinytuya

CONF = os.environ.get("TUYA_CONF", os.path.expanduser("~/.config/a733-lab/tuya.json"))


def device():
    with open(CONF, encoding="utf-8") as fh:
        c = json.load(fh)
    d = tinytuya.OutletDevice(c["id"], c["ip"], c["key"], version=float(c.get("version", 3.3)))
    d.set_socketTimeout(5)
    d.set_socketRetryLimit(3)
    return d


def status(d):
    st = d.status()
    if "dps" not in st:
        raise RuntimeError(f"tomada não respondeu: {st}")
    dps = st["dps"]
    # dps 1 = relé; 18 = mA; 19 = W x10; 20 = V x10 (tomadas Tuya com medição)
    return {
        "ligada": dps.get("1"),
        "mA": dps.get("18"),
        "W": (dps.get("19") or 0) / 10,
        "V": (dps.get("20") or 0) / 10,
    }


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd not in ("on", "off", "status"):
        sys.exit("uso: power-tuya.py on|off|status")
    d = device()
    if cmd in ("on", "off"):
        want = cmd == "on"
        for _ in range(3):
            d.set_status(want, 1)
            time.sleep(1)
            if status(d)["ligada"] == want:
                break
        else:
            sys.exit(f"ERRO: a tomada não confirmou '{cmd}'")
    print(json.dumps(status(d)))


if __name__ == "__main__":
    main()
