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
# DoD view (#54): DOD_MAP is a JSON {dod_id: rule}; see lab/profiles/trixie-dod.json.
dod_map = os.environ.get("DOD_MAP")
if dod_map:
    with open(dod_map, encoding="utf-8") as fh:
        mapping = {k: v for k, v in json.load(fh).items() if not k.startswith("_")}
    dod = {}
    for dod_id, rule in mapping.items():
        names = rule["tests"]
        why = []
        if any(n not in tests for n in names):
            status = "not_run"
            why.append("missing: " + " ".join(n for n in names if n not in tests))
        elif not all(tests[n]["pass"] for n in names):
            status = "fail"
        else:
            status = "pass"
            need = rule.get("min_boots")
            if need:
                per = rule.get("per_boot")
                files = sorted(glob.glob(os.path.join(out_dir, f"teste-{per}-b[0-9][0-9].txt"))) if per else []
                good = boots_ok
                if per:
                    good = sum(1 for f in files if tests.get(os.path.basename(f)[6:-4], {}).get("pass"))
                if boots_ok < boots or good < boots:
                    status = "fail"
                    why.append(f"{min(boots_ok, good)}/{boots} boots good")
                elif boots < need:
                    status = "partial"
                    why.append(f"{boots} boot(s) run, criterion needs {need}")
            if status == "pass" and rule.get("partial_only"):
                status = "partial"
                why.append(rule["partial_only"])
        dod[dod_id] = {"status": status, "tests": names, "why": "; ".join(why)}
    summary["dod"] = dod
print(json.dumps(summary, indent=2, ensure_ascii=False))
