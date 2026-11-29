# sun60i-a733-bringup

Bring-up do **kernel Linux mainline** na **Radxa Cubie A7A** (Allwinner A733, família `sun60i`),
com Debian sem interface gráfica. Foco: Ethernet gigabit estável (M3) e, depois, PCIe/NVMe (M5).
As correções são enviadas à comunidade (linux-sunxi / Armbian).

O trabalho é feito por agentes Claude Code com papéis separados (coordenador, gerente, dev de
kernel, lab, pesquisador, elo upstream). O humano decide nos gates e envia os patches.

- Especificação: [`docs/SPEC.md`](docs/SPEC.md)
- Regras dos agentes: [`CLAUDE.md`](CLAUDE.md) e [`.claude/agents/`](.claude/agents/)
- Referências e pistas: [`docs/referencias.md`](docs/referencias.md), [`docs/achados/`](docs/achados/)

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `base.conf` | repositório e tag base do kernel |
| `series.txt` | séries externas (lore) aplicadas com `b4 shazam` |
| `patches/` | nossos patches, em ordem |
| `config/` | fragmentos de configuração do kernel |
| `scripts/` | build e utilidades |
| `lab/` | scripts do laboratório (VM + placa) |
| `docs/` | especificação, decisões, achados |
| `upstream/` | rascunhos de séries e posts (o humano envia) |

## Uso rápido

```sh
scripts/build.sh            # compila: out/Image, out/dtbs/, out/modules.tar.gz, out/manifest.json
lab/run.sh out boot eth     # (só no lab) instala, inicia, testa e gera logs/
```

## Status

Marco atual: **M0 — Infraestrutura**. Veja a issue fixada "Status do projeto".
