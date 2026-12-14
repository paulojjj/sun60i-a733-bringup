# Specification — sun60i-a733-bringup

Editable version with diagrams: https://claude.ai/artifact/G1RxrMffhC8Ap2tovTKuB2
This file is the reference copy for the agents. Goal changes are a human gate.

## 1. Objective and scope

Run headless Debian on the Radxa Cubie A7A on a mainline kernel, fix the blockers and send the
fixes to the community, with the minimum of human intervention. After the trixie release, bring the
same fixes and tests to the Armbian image for the board (M6, decision 0021).

**In scope:** mainline kernel (6.18.y or 7.x) + A733 series under review + our patches;
gigabit Ethernet (P1); PCIe/NVMe (P2); basic stability (boot, microSD, USB, temperature,
reboot); patches, reports and `Tested-by:` for the community.

**Out of scope:** GPU, NPU, video, HDMI/DP, camera; overclocking or non-factory voltages;
writing SPI/eMMC without approval; new drivers from scratch (porting from the BSP only with a gate).

## 2. Success criteria (initial goals)

| Area | Criterion | How to measure |
|---|---|---|
| Boot | 20/20 cold starts to login | serial, `lab/testes/boot.sh` |
| Ethernet | 1000 Mb/s full link, no flapping | `ethtool eth0`, `dmesg` |
| Ethernet | ≥ 900 Mbit/s in each direction | `iperf3` 60 s forward and reverse |
| Ethernet | 0 errors / 0 drops in 24 h under load | `ethtool -S`, `ip -s link` |
| Stability | 24 h without hanging, temperature recorded | `uptime`, thermal probe |
| NVMe | detected in 20/20 boots | `lspci`, `nvme list` |
| NVMe | sequential read/write, 24 h without errors | `fio`, `dmesg` |
| Upstream | patch sent and answered by a maintainer | lore link |

## 3. Roles

See `CLAUDE.md` and `.claude/agents/`. Human: approves gates, handles the hardware, signs, and sends or expressly authorizes each e-mail (decision 0013).

## 4. Flow

`status:backlog → status:pronta → status:em-desenvolvimento → status:em-teste → status:em-revisao → status:concluida`

A manager rejection goes back to `em-desenvolvimento` with a reason. 3rd rejection or gate → `needs-human`.

## 5. Architecture

- **Repository** (source of truth): patch queue on a fixed base.
- **Build:** `scripts/build.sh`, on the VM's self-hosted runner (private repo: Actions minutes
  are limited). Hosted Actions only does quick checks (`check.yml`).
- **Lab:** Linux VM with a self-hosted runner, UART adapter, smart plug; the board has a
  safe kernel (BSP) as default and a test kernel chosen over serial for each test.

## 6. Milestones

| Milestone | Contents | Exit gate |
|---|---|---|
| M0 Infrastructure | repo, CI, VM/runner, UART, plug, agents | lab installs and boots on its own a kernel coming from the pipeline |
| M1 Baseline | BSP and mainline logs: dmesg, clk_summary, DT, network | report approved by the manager |
| M2 Own kernel | our mainline built and booted by the lab | 20/20 automatic boots |
| M3 Ethernet | BSP vs mainline (RGMII delays, clocks, PHY), patch, tests | Ethernet criteria reproduced by the manager |
| M4 Community | Armbian post, `Tested-by`, our series | human reviews, signs, and sends or authorizes the send (decision 0013) |
| M5 PCIe/NVMe | investigation; BSP port only if approved | human decision to port |
| M6 Armbian edge image | the Armbian `radxa-cubie-a7a` board (armbian/build #11572, family `sun60iw2`, `edge`) built and tested with our battery; our fixes missing there sent as an armbian/build PR; `Tested-by` on their PRs (decision 0021) | the armbian/build image passes the REG-01 subset; the PR is posted by the human or with their per-post authorization |
| M7 Help sunxi/for-next | test, review and `Tested-by` on the A733 / Cubie A7A series of others first; then our own patches, one at a time, after a recorded duplicate search; kernel process and courtesy (decision 0025, plan `docs/planos/m7-sunxi-upstream.md`) | DOD-UP2-01..06 in the plan; every e-mail reviewed and authorized by the human (decision 0013) |

## 7. Upstream

Kernel policy for AI (Documentation/process/coding-assistants.rst): agents do not add
`Signed-off-by`; patches carry `Assisted-by:`; a bug fix requires reproduction; only the human sends, or an agent sends after the human's express authorization for that specific e-mail (decision 0013).
Order: Armbian forum → maintainer of the affected series → own series (linux-sunxi,
linux-arm-kernel, recipients from `get_maintainer.pl`).

## 8. Main risks

Wrong PMIC voltage (human gate); board hung with nobody around (plug + safe kernel);
claims without proof (evidence rule + manager); duplicated work (researcher + post first);
series changing versions (fixed base + planned rebase); Claude plan consumption (cap of 3
attempts per issue); exposure through the runner (isolated VM, jobs only from the repo's own PRs).

## 9. Open decisions

- [x] Repository `paulojjj/sun60i-a733-bringup`, private for now (2026-11-29).
- [ ] Host/hypervisor of the Linux VM and how the UART adapter reaches it.
- [ ] Smart plug or USB relay model.
- [ ] Kernel base: proposal v7.2.7 + Armbian PR #10712 queue (decision 0002, awaiting merge).
- [ ] Keep or adjust the goals in section 2.
- [ ] Weekly budget for Claude plan usage.
- [ ] When to make the repository public (suggestion: M4).
