# 0025 — M7: help sunxi/for-next

Date: 2026-12-13. Decided by: the human (chat, 2026-12-13: "the goal is to help sunxi/for-next as
much as possible, always following good testing and coding practice and the courtesy expected in
Linux"; "sim" to the M7 proposal).

## Decision
- New milestone M7 in `docs/SPEC.md`, plan and criteria (DOD-UP2-01..06) in
  `docs/planos/m7-sunxi-upstream.md`.
- Order: test and review the series of others (Tested-by / Reviewed-by with lab evidence) before
  sending our own patches; ask the authors on-list before posting work that overlaps theirs.
- Every submission follows the global rule (search maintainer trees, linux-next, mainline, lore
  first) and CLAUDE.md rules 2-4 (the human's SoB, Assisted-by, per-e-mail authorization).
- The CPU PLL/OPP work stays lab-only.
