#!/usr/bin/env python3
"""Gera resultado.json a partir de um diretório de logs do lab/run.sh.

Uso: summarize.py <dir> <boots_pedidos> <boots_ok> <volta_seguro>
Lê as linhas 'RESULT <nome> PASS|FAIL [detalhe]' e 'METRIC <nome> <valor> [unidade]'
dos arquivos teste-*.txt.
"""
import glob
import json
import os
import sys

out_dir, boots, boots_ok, safe = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
with open(os.path.join(out_dir, "manifest.json"), encoding="utf-8") as fh:
    manifest = json.load(fh)

tests = {}
for path in sorted(glob.glob(os.path.join(out_dir, "teste-*.txt"))):
    name = os.path.basename(path)[len("teste-"):-len(".txt")]
    results, metrics = [], []
    with open(path, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            parts = line.strip().split(None, 3)
            if len(parts) >= 3 and parts[0] == "RESULT":
                results.append({"check": parts[1], "status": parts[2],
                                "detail": parts[3] if len(parts) > 3 else ""})
            elif len(parts) >= 3 and parts[0] == "METRIC":
                metrics.append({"name": parts[1], "value": parts[2],
                                "unit": parts[3] if len(parts) > 3 else ""})
    ok = bool(results) and all(r["status"] == "PASS" for r in results)
    tests[name] = {"pass": ok, "results": results, "metrics": metrics}

summary = {
    "manifest": manifest,
    "logdir": os.path.basename(os.path.normpath(out_dir)),
    "boots": {"requested": boots, "ok": boots_ok},
    "returned_to_safe": safe == "OK",
    "tests": tests,
    "pass": boots_ok == boots and safe == "OK" and all(t["pass"] for t in tests.values()),
}
if os.environ.get("PROFILE"):
    summary["profile"] = os.environ["PROFILE"]
if os.environ.get("DURATION_S"):
    summary["duration_s"] = int(os.environ["DURATION_S"])
# DoD view (#54): DOD_MAP is a JSON {dod_id: [test, ...]}; an id passes when all its tests ran
# and passed, is "not_run" when one of them did not run.
dod_map = os.environ.get("DOD_MAP")
if dod_map:
    with open(dod_map, encoding="utf-8") as fh:
        mapping = {k: v for k, v in json.load(fh).items() if not k.startswith("_")}
    dod = {}
    for dod_id, names in mapping.items():
        ran = [n for n in names if n in tests]
        if len(ran) < len(names):
            status = "not_run"
        else:
            status = "pass" if all(tests[n]["pass"] for n in names) else "fail"
        dod[dod_id] = {"status": status, "tests": names}
    summary["dod"] = dod
print(json.dumps(summary, indent=2, ensure_ascii=False))
