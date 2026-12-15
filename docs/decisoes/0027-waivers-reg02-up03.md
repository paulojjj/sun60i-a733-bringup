# 0027 — Waivers for DOD-REG-02 and DOD-UP-03 (trixie release)

Date: 2026-12-14. Status: **proposed**; accepted when the human approves this PR (chat).
Decided by: the human. Context: section 6 of `docs/definicao-de-pronto.md` (a `should` must be `met`
or have an accepted waiver in `docs/decisoes/`).

## DOD-REG-02 (should): REG-01 battery on every kernel-input PR, merge blocked on failure

- State: `partial`. The PR lab job builds and boots; the full REG-01 battery runs on release tags and
  on request (label `teste:pedido` / `teste:bateria`, or a `workflow_dispatch` on the tag).
- Decision 0024 (human, 2026-12-13): the battery runs on tags and important builds, not on every
  kernel PR, so the board is not busy all the time. Running it on every PR would contradict it.
- Branch protection is free since the repository became public (2026-12-14), but it would block
  every PR on ~30 min of board time, which is what 0024 avoids.
- **Waiver:** for this release REG-02 is read as "every release tag runs REG-01 before it is
  published" (0024). A tag that fails REG-01 is not published. Stays a goal for a later release if
  the lab gets a second board.

## DOD-UP-03 (should): `[PATCH net]` reporting the stmmac regression

- State: `partial`. Our `[PATCH net]` was sent on 2026-12-06 with the human's authorization and
  withdrawn the same day: it duplicated Maxime Chevallier's fix, already applied to `net` on
  2026-11-18 as 686b5f47f8cc (finding 0012, #67).
- That fix is in mainline since v7.4-rc4 and in our base (v7.4-rc6); `series.txt` no longer carries
  it. The criterion's goal (the regression fixed upstream) is reached, by another author.
- **Waiver:** UP-03 is waived for this release; the lesson became the global rule "search for an
  existing fix before sending" (memory and CLAUDE.md). Upstream contribution is tracked by M7
  (DOD-UP2-*), where a Tested-by and a patch were sent on 2026-12-14 (#181, #186).
