# 0009 — The human's Signed-off-by on upstream patches

- **Date:** 2026-11-30, ~19:45
- **Decided by:** human: "You can always add the Signed-off-by."
- **Context:** CLAUDE.md rule 3 says agents do not add `Signed-off-by`.

## What was decided

- Permanent exception to rule 3: every patch destined for the kernel carries the human's `Signed-off-by`
  (full name), right before `Assisted-by: Claude:<model> [tools]`, with author and
  committer the same.
- The SoB is the human's DCO certification: it only counts after they review the patch.
- Sending remains a human gate (rule 4 does not change).

## Pending

CLAUDE.md rule 3 updated on 2026-11-30 with the human's authorization.
