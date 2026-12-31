# sun60i-a733-bringup

Headless **Debian 13 (trixie)** on a **mainline Linux kernel** for the **Radxa Cubie A7A**
(Allwinner A733, `sun60i` family), with first support for the **Cubie A7Z**.

This is a bring-up and test repository, not a kernel fork: a pinned mainline base, patch series from
the mailing lists, our own patches, the scripts to build them, and the records of the tests on real
boards. Fixes are sent back to the community (linux-sunxi, Armbian).

## Status

Latest tag: **`trixie-rc4`** (2026-12-21), Linux v7.4. The regression battery on the Cubie A7A passed
with 64 checks and 0 failures ([finding 0040](docs/achados/0040-trixie-rc4-reg01.md)).

| Feature | Cubie A7A | Cubie A7Z |
|---|---|---|
| Boot from microSD | works | works |
| Gigabit Ethernet | works, 938 Mbit/s each way | no Ethernet on the board |
| Wi-Fi (AIC8800, out-of-tree driver) | works | works |
| Bluetooth | scan works, pairing not tested | controller detected, not tested |
| USB storage | works | not tested |
| CPU frequency scaling | works, lab-only patches | not available |
| PCIe / NVMe | **off**: the driver does not build on this base | not tested |
| Fan control | **not available** | not tested |

Details: [known limitations](docs/limitations.md), [first boot of the A7Z](docs/achados/0042-a7z-first-boot.md).
Current work: [status issue](https://github.com/paulojjj/sun60i-a733-bringup/issues/8).

> **Warning:** the release kernel carries lab-only changes, including CPU voltages taken from one
> specific board. Another board may need other values. Read the limitations before using it.

There are no ready-made images: you build the kernel yourself.

## Quick start

Read the [user guide](docs/user-guide.md) (draft) for the full steps: build, card, installation, updates.

```sh
export CROSS_COMPILE=aarch64-linux-gnu-
PROFILE=release scripts/build.sh    # out/: Image, dtbs/, modules.tar.gz, config, manifest.json
```

The script deletes and re-creates `out/`.

## Where to find things

| Path | Contents |
|---|---|
| [`docs/user-guide.md`](docs/user-guide.md) | build, install and update |
| [`docs/limitations.md`](docs/limitations.md) | what does not work or needs care |
| [`docs/upstream-state.md`](docs/upstream-state.md) | state of each patch upstream |
| [`docs/board-components.md`](docs/board-components.md) | annotated photos of the Cubie A7A |
| [`docs/SPEC.md`](docs/SPEC.md), [`docs/definicao-de-pronto.md`](docs/definicao-de-pronto.md) | goals and definition of done |
| `docs/achados/` | numbered findings (`NNNN-*.md`), with the raw test data next to them |
| `docs/decisoes/` | numbered decisions |
| `docs/rascunhos/`, `upstream/` | drafts of messages and patch series |
| `base.conf`, `series.txt` | kernel base; external series applied with `b4 shazam` |
| `patches/`, `profiles/` | our patches, in order; build profiles (`release` is the one to use) |
| `patches-lab/`, `vendor/` | experimental patches; third-party patch queues |
| `config/`, `scripts/`, `packaging/` | kernel config, build scripts, Debian packages |
| `lab/` | scripts that install and test on the boards |

Some directory names are in Portuguese: `achados` = findings, `decisoes` = decisions,
`rascunhos` = drafts.

## How the work is done

Most of the work is done by Claude Code agents. A human decides on voltages, boot media, the kernel
base and everything sent to other projects. The rules are in [`CLAUDE.md`](CLAUDE.md).

## Licence

- Code, scripts, configuration and our kernel patches: **GPL-2.0-only** ([`LICENSE`](LICENSE)), unless
  the file says otherwise.
- Our documentation, photos and test data in `docs/`: **CC-BY-4.0**
  ([`LICENSES/CC-BY-4.0.txt`](LICENSES/CC-BY-4.0.txt)).
- Third-party material keeps its own licence and is not covered by the two above. This includes
  `vendor/`, patches by other authors (see their `From:` lines), device trees extracted from the
  vendor system, and the excerpts of Radxa schematics (`esquema-*.png`).
- The AIC8800 firmware is not distributed here
  ([decision 0028](docs/decisoes/0028-never-distribute-aic8800-firmware.md)).
