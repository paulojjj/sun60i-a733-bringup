#!/usr/bin/env python3
"""DOD-KERN-01: are two kernel builds the same kernel? Compares two build.sh artifact dirs (or a
dir and a lab log dir holding manifest.json): base, profile, patch list (subjects, in order), the
config without CONFIG_LOCALVERSION (which carries KREL_SUFFIX) and, when both manifests have it,
the source tree hash. Commit dates, repo_sha, build time and the release name are ignored.
Usage: compare-manifest.py <dir-a> <dir-b>   exit 0 = same kernel, 1 = differs."""
import hashlib, json, os, sys


def load(d):
    m = json.load(open(os.path.join(d, "manifest.json")))
    pt = os.path.join(d, "patches.txt")
    subj = [l.split(" ", 1)[1] if " " in l else l for l in open(pt).read().splitlines()] if os.path.exists(pt) else None
    cf = os.path.join(d, "config")
    if os.path.exists(cf):
        lines = [l for l in open(cf).read().splitlines(True) if not l.startswith("CONFIG_LOCALVERSION=")]
        m.setdefault("config_sha256", hashlib.sha256("".join(lines).encode()).hexdigest())
    return m, subj


(a, sa), (b, sb) = load(sys.argv[1]), load(sys.argv[2])
bad = 0
compared = set()
for k in ("base_sha", "profile", "patch_count", "config_sha256", "kernel_tree"):
    if k not in a or k not in b:
        print(f"SKIP {k}: missing in {'a' if k not in a else 'b'}")
        continue
    ok = a[k] == b[k]
    compared.add(k)
    bad += not ok
    print(f"{'SAME' if ok else 'DIFF'} {k}: {a[k]}" + ("" if ok else f" != {b[k]}"))
if sa is None or sb is None:
    print("SKIP patches: patches.txt missing")
elif sa == sb:
    compared.add("patches")
    print(f"SAME patches: {len(sa)} subjects in the same order")
else:
    bad += 1
    for i, (x, y) in enumerate(zip(sa, sb)):
        if x != y:
            print(f"DIFF patches: first difference at {i + 1}: {x!r} != {y!r}")
            break
    else:
        print(f"DIFF patches: {len(sa)} vs {len(sb)} subjects")
# Base and profile alone do not identify a kernel: the config and the sources must be compared too.
if not bad and not ("config_sha256" in compared and compared & {"patches", "kernel_tree"}):
    print("RESULT kern01_same_kernel FAIL not enough to compare (need the config and the patch list or tree)")
    sys.exit(1)
print("RESULT kern01_same_kernel", "PASS" if not bad else f"FAIL {bad} difference(s)")
sys.exit(1 if bad else 0)
