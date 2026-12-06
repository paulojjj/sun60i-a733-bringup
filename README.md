# sun60i-a733-bringup

Bring-up of the **mainline Linux kernel** on the **Radxa Cubie A7A** (Allwinner A733, `sun60i`
family), with headless Debian. Focus: stable gigabit Ethernet (M3) and, afterwards, PCIe/NVMe (M5).
Fixes are sent to the community (linux-sunxi / Armbian).

The work is done by Claude Code agents with separate roles (coordinator, manager, kernel dev,
lab, researcher, upstream liaison). The human decides at the gates and sends the patches.

- Specification: [`docs/SPEC.md`](docs/SPEC.md)
- Agent rules: [`CLAUDE.md`](CLAUDE.md) and [`.claude/agents/`](.claude/agents/)
- References and leads: [`docs/referencias.md`](docs/referencias.md), [`docs/achados/`](docs/achados/)

## Layout

| Path | Contents |
|---|---|
| `base.conf` | kernel base repository and tag |
| `series.txt` | external series (lore) applied with `b4 shazam` |
| `patches/` | our patches, in order |
| `config/` | kernel config fragments |
| `scripts/` | build and utilities |
| `lab/` | lab scripts (VM + board) |
| `docs/` | specification, decisions, findings |
| `upstream/` | drafts of series and posts (the human sends them, or authorizes each send: decision 0013) |

## Quick start

```sh
scripts/build.sh            # builds: out/Image, out/dtbs/, out/modules.tar.gz, out/manifest.json
lab/run.sh out boot eth     # (lab only) installs, boots, tests and produces logs/
```

## Status

Current milestone: **M0 — Infrastructure**. See the pinned issue "Status do projeto".
