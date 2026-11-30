#!/usr/bin/env python3
"""Compara dois retratos (lab/testes/retrato.sh) — plano 0001, Fase 0.

Uso: retrato-compara.py <retrato_A.txt[.gz]> <retrato_B.txt[.gz]> <saida_dir> [--nomes BSP,mainline]

Gera em <saida_dir>: A.dts e B.dts (decompilados, ordenados) e compara.md com:
nós por endereço (só em um lado / status diferente / compatible diferente), reguladores,
clocks com taxa diferente, função dos pinos e dispositivos sem driver.
Precisa do dtc no PATH. Só lê os arquivos de entrada.
"""
import base64, gzip, io, re, subprocess, sys, tarfile, os
from collections import OrderedDict


def secoes(caminho):
    s, atual = OrderedDict(), None
    abre = gzip.open if caminho.endswith(".gz") else open
    for linha in abre(caminho, "rt", errors="replace"):
        linha = linha.rstrip("\n")
        if linha.startswith("BATIMENTO "):
            continue
        if linha.startswith("=== SECAO "):
            atual = linha[10:].strip()
            s[atual] = []
        elif atual:
            s[atual].append(linha)
    return s


def dts_de(s, destino):
    if "fdt-base64" in s:
        blob = base64.b64decode("".join(s["fdt-base64"]))
        arg = ["-I", "dtb", "-"]
    elif "dt-tar-base64" in s:
        tmp = destino + ".fs"
        tarfile.open(fileobj=io.BytesIO(base64.b64decode("".join(s["dt-tar-base64"])))).extractall(tmp)
        blob, arg = None, ["-I", "fs", os.path.join(tmp, "device-tree")]
    else:
        return ""
    r = subprocess.run(["dtc", "-q", "-s", "-O", "dts"] + arg, input=blob, capture_output=True)
    txt = r.stdout.decode(errors="replace")
    open(destino, "w").write(txt)
    return txt


def nos(dts):
    """{caminho: {prop: valor}} a partir do texto do dtc (um nó ou propriedade por linha)."""
    res, pilha = {}, []
    for linha in dts.splitlines():
        t = linha.strip()
        m = re.match(r"^(?:[\w-]+:\s*)?([\w@,.+-]+|/)\s*\{$", t)
        if m:
            pilha.append(m.group(1))
            res["/".join(pilha).replace("//", "/") or "/"] = {}
        elif t == "};":
            pilha and pilha.pop()
        elif pilha and (m := re.match(r"^([\w,.#+?-]+)\s*(?:=\s*(.*))?;$", t)):
            res["/".join(pilha).replace("//", "/")][m.group(1)] = (m.group(2) or "").strip()
    return res


def chave_endereco(caminho):
    """Endereço da unidade do último componente (para casar nós com nomes diferentes)."""
    base = caminho.rsplit("/", 1)[-1]
    if "@" not in base:
        return None
    a = base.split("@", 1)[1].split(",")[0].lower().lstrip("0") or "0"
    pai = caminho.rsplit("/", 1)[0]
    return (pai.count("/"), a) if re.search(r"(^|/)soc(@\w+)?$", pai) or pai == "/" else None


def resumo_nos(na, nb, nomes):
    out = []
    ia = {chave_endereco(p): p for p in na if chave_endereco(p)}
    ib = {chave_endereco(p): p for p in nb if chave_endereco(p)}
    so_a = sorted(set(ia) - set(ib), key=lambda k: int(k[1], 16) if re.fullmatch("[0-9a-f]+", k[1]) else 0)
    so_b = sorted(set(ib) - set(ia), key=lambda k: int(k[1], 16) if re.fullmatch("[0-9a-f]+", k[1]) else 0)
    st = lambda n: n.get("status", '"okay"').strip('"')
    for nome, so, idx, outro in ((nomes[0], so_a, ia, na), (nomes[1], so_b, ib, nb)):
        out.append(f"\n### Nós (por endereço, filhos de / e /soc) só no {nome}: {len(so)}\n")
        out.append("| endereço | nó | compatible | status |\n|---|---|---|---|")
        for k in so:
            p = idx[k]; n = outro[p]
            out.append(f"| {k[1]} | `{p}` | {n.get('compatible','')[:70]} | {st(n)} |")
    out.append(f"\n### Nós nos dois lados com status ou compatible diferentes\n")
    out.append(f"| endereço | {nomes[0]} | {nomes[1]} |\n|---|---|---|")
    for k in sorted(set(ia) & set(ib), key=lambda k: k[1].zfill(16)):
        a, b = na[ia[k]], nb[ib[k]]
        if st(a) != st(b) or a.get("compatible") != b.get("compatible"):
            out.append(f"| {k[1]} | `{ia[k].rsplit('/',1)[-1]}` {st(a)} {a.get('compatible','')[:50]} "
                       f"| `{ib[k].rsplit('/',1)[-1]}` {st(b)} {b.get('compatible','')[:50]} |")
    return out


def reguladores(s, n):
    """Chave = trilha do PMIC (nome do nó sob "regulators", ex. dcdc1) quando der para saber."""
    trilha = {v["regulator-name"].strip('"'): k.rsplit("/", 1)[-1]
              for k, v in n.items() if "/regulators/" in k and "regulator-name" in v}
    r = {}
    for l in s.get("regulator_sysfs", []):
        c = l.split("|")
        if c and c[0]:
            nome = re.sub(r"^axp\d+-", "", c[0])
            r[trilha.get(c[0], nome)] = dict([x.split("=", 1) for x in c[1:] if "=" in x], nome=c[0])
    return r


def clocks(s):
    r = {}
    for l in s.get("clk_summary", []):
        c = l.split()
        if len(c) >= 5 and c[1].isdigit() and c[4].isdigit():
            r[c[0]] = (int(c[1]), int(c[4]))   # enable_cnt, rate
    return r


def pinos(s):
    r = {}
    for sec, linhas in s.items():
        if not sec.startswith("pinmux "):
            continue
        for l in linhas:
            m = re.match(r"pin \d+ \((\w+)\):\s*(.*)", l)
            if m:
                v = m.group(2)
                r[m.group(1)] = "" if v.startswith("UNCLAIMED") else re.sub(r"\s*\(HOG\)", "", v)
    return r


def sem_driver(s):
    return sorted(l.split()[0] for l in s.get("drivers-platform", []) if len(l.split()) == 1)


def main():
    a_f, b_f, saida = sys.argv[1:4]
    nomes = sys.argv[sys.argv.index("--nomes") + 1].split(",") if "--nomes" in sys.argv else ["A", "B"]
    os.makedirs(saida, exist_ok=True)
    sa, sb = secoes(a_f), secoes(b_f)
    na, nb = nos(dts_de(sa, f"{saida}/{nomes[0]}.dts")), nos(dts_de(sb, f"{saida}/{nomes[1]}.dts"))
    o = [f"# Retrato {nomes[0]} × {nomes[1]}\n", f"- {nomes[0]}: `{a_f}`", f"- {nomes[1]}: `{b_f}`"]
    for nome, s in zip(nomes, (sa, sb)):
        o.append(f"- {nome}: `{(s.get('info') or ['?'])[0][:110]}`")
    o.append(f"\nNós no DT: {nomes[0]} {len(na)}, {nomes[1]} {len(nb)}.")
    o += resumo_nos(na, nb, nomes)

    ra, rb = reguladores(sa, na), reguladores(sb, nb)
    o.append(f"\n## Reguladores (sysfs)\n\n| nome | {nomes[0]} µV / estado | {nomes[1]} µV / estado |\n|---|---|---|")
    for n in sorted(set(ra) | set(rb)):
        f = lambda r: f"{r[n].get('microvolts','')} {r[n].get('state','')}" if n in r else "—"
        g = lambda r: f"{f(r)} `{r[n]['nome']}`" if n in r and r[n]['nome'] != n else f(r)
        marca = " **≠**" if n in ra and n in rb and f(ra) != f(rb) else ""
        o.append(f"| {n}{marca} | {g(ra)} | {g(rb)} |")

    ca, cb = clocks(sa), clocks(sb)
    o.append(f"\n## Clocks com mesmo nome e taxa ou ativação diferentes\n\n"
             f"(só em {nomes[0]}: {len(set(ca)-set(cb))}, só em {nomes[1]}: {len(set(cb)-set(ca))}, "
             f"em comum: {len(set(ca)&set(cb))})\n\n| clock | {nomes[0]} Hz (en) | {nomes[1]} Hz (en) |\n|---|---|---|")
    for n in sorted(set(ca) & set(cb)):
        if ca[n][1] != cb[n][1] or bool(ca[n][0]) != bool(cb[n][0]):
            o.append(f"| {n} | {ca[n][1]} ({ca[n][0]}) | {cb[n][1]} ({cb[n][0]}) |")

    pa, pb = pinos(sa), pinos(sb)
    o.append(f"\n## Pinos com uso diferente (vazio = livre)\n\n| pino | {nomes[0]} | {nomes[1]} |\n|---|---|---|")
    for p in sorted(set(pa) | set(pb), key=lambda x: (x[:2], int(re.sub(r"\D", "", x) or 0))):
        if pa.get(p, "?") != pb.get(p, "?") and (pa.get(p) or pb.get(p)):
            o.append(f"| {p} | {pa.get(p, '?')} | {pb.get(p, '?')} |")

    for nome, s in zip(nomes, (sa, sb)):
        o.append(f"\n## {nome}: dispositivos de plataforma sem driver\n")
        o.append(", ".join(f"`{d}`" for d in sem_driver(s)) or "(nenhum)")
        dd = [l for l in s.get("devices_deferred", []) if l.strip() and not l.startswith("(ausente")]
        o.append(f"\nAdiados (deferred): " + ("; ".join(dd) if dd else "nenhum"))
        o.append(f"\nUSB:\n```\n" + "\n".join(s.get("lsusb", [])) + "\n```")
    open(f"{saida}/compara.md", "w").write("\n".join(o) + "\n")
    print(f"{saida}/compara.md")


if __name__ == "__main__":
    main()
