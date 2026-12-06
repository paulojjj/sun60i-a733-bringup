# 0012 — Definition of done for Debian 13 (trixie) on the mainline kernel

- **Date:** 2026-12-06
- **Status:** **accepted** by the human on 2026-12-06 (gate "change the specification's goals", rule 2
  of `CLAUDE.md`): all recommendations of section 7 of the DoD
- **Issue/PR:** #32
- **Proposed by:** product role (`.claude/agents/produto.md`)

## Context

The project's goals in `docs/SPEC.md` section 2 cover Ethernet, boot, 24 h stability, NVMe and
upstream, but they do not say when a user can run Debian 13 (trixie) on the mainline kernel on the
Cubie A7A and trust it. Wi-Fi (the human's priority over NVMe), kernel updates inside trixie, power
loss, the regression suite and user documentation are not in the SPEC. The trixie root exists since
finding 0013, and the Ethernet freeze was root-caused on 2026-12-06 (finding 0012, `patches/0007`),
so it is time to define the finish line.

## Proposal

Adopt `docs/definicao-de-pronto.md` v0.1:

- 46 criteria (27 `must`, 16 `should`, 3 `nice`) covering boot and install, kernel, stability and
  safety, each peripheral, the regression suite, upstream state and documentation. Each criterion has
  a test, a pass threshold, the evidence expected and a cited reference (SPEC, external practice, or
  a BSP baseline measured in this project).
- The SPEC goals stay as they are; every SPEC goal appears as a `must` (NVMe and "patch sent and
  answered" included), so nothing is lowered without a decision.
- Release rule: done when every `must` is `met` and every `should` is `met` or has a waiver in
  `docs/decisoes/`.

## Open points for the human

Listed as D1–D12 in section 7 of `docs/definicao-de-pronto.md`. The main ones:

1. Approve the criteria and the priority split (D1).
2. Waivers for the first release: NVMe (D2, blocked on hardware) and "patch answered by a
   maintainer" (D3). Recommendation: waive both for the trixie release, keep them as project goals.
3. Thresholds: soak length, sample sizes (D4), Ethernet drops versus the BSP rate (D5), bidir
   throughput (D6), Wi-Fi soak length and the out-of-tree driver (D7).
4. Scope: Bluetooth (D8), LAB-only items in the release kernel (D9), kernel base (D10).

## Consequences

- The manager validates evidence against the DoD ids; the coordinator creates issues from the
  next-step list (section 5 of the DoD).
- Changing scope or lowering a `must` later needs a new decision; refining tests and thresholds
  within the approved scope is done by the product role.

## Decision (2026-12-06)

The human accepted every recommendation (D1–D12, recorded in section 7 of
`docs/definicao-de-pronto.md`):

- DoD v0.1 adopted as written.
- Waivers for the first trixie release only: DOD-NVME-01/02 (no adapter) and DOD-UP-02 (maintainer
  reply). They stay project goals; DOD-UP-01 still gates.
- Ethernet: 0 errors, drops ≤ the BSP rate; bidir ≥ 90 % of the BSP is a `should`.
- Out-of-tree AIC8800 driver acceptable if documented; Wi-Fi load test 1 h plus the 24 h mixed soak;
  Bluetooth `should`; LAB-only items may ship if listed in DOC-02.
- Release on the pinned `sunxi/for-next` base.
- No RTC battery fitted (board photos). Serial reconnection date still open.
- Release work tracked with the label `marco:trixie`.
- Separately, the soak of the Ethernet fix was shortened to 6 h; the 24 h runs are done on the release
  kernel.
