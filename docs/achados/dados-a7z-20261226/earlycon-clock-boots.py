#!/usr/bin/env python3
# Run on the board: times (s) of the UART handover in every boot kept in the journal. Missing lines print "-".
import json, subprocess
def ms(v): return " ".join("%.2f" % x for x in v)
rows = []
for l in subprocess.run(["journalctl", "--list-boots", "--no-pager"], capture_output=True, text=True).stdout.splitlines():
    try: b = int(l.split()[0])
    except (ValueError, IndexError): continue
    out = subprocess.run(["journalctl", "-k", "-b", str(b), "-o", "json", "--no-pager"], capture_output=True, text=True).stdout
    k = [(int(x.get("_SOURCE_BOOTTIME_TIMESTAMP", x.get("_SOURCE_MONOTONIC_TIMESTAMP", 0))) / 1e6, x["MESSAGE"])
         for x in map(json.loads, out.splitlines()) if isinstance(x.get("MESSAGE"), str)]
    at = lambda s: next((t for t, m in k if s in m), None)
    cmd = next((m for t, m in k if "Kernel command line" in m), "")
    ver = next((m for t, m in k if "Linux version" in m), "")
    if not ver: continue
    rows.append(("earlycon" in cmd, "clk_ignore_unused" in cmd, ver.split()[2].split("bringup-")[-1] + ver[ver.find(" #"):][:3],
                 at("2000000.pinctrl: init"), at("clk: Disabling unused"), at("2500000.serial: ttyS0"), at("4200000.usb: new USB"), b))
for ec in (True, False):
    v = sorted((r[4] - r[3]) * 1000 for r in rows if r[0] == ec and r[3] and r[4])
    n = sum(1 for r in rows if r[0] == ec)
    print("# earlycon=%d: %d boots, %d with both lines; switch-off minus pinctrl, ms: smallest %s; largest %s" % (ec, n, len(v), ms(v[:6]), ms(v[-2:])))
print("# earlycon ignore_unused kernel pinctrl clocks_off ttyS0 ehci1_bus journal_boot")
for r in rows: print(int(r[0]), int(r[1]), r[2].replace(" ", ""), *("%.4f" % x if x else "-" for x in r[3:7]), r[7])
