# 0024 — Lab battery on tags and important builds, not on every kernel PR

Date: 2026-12-13. Decided by: the human (chat, 2026-12-13: the lab tests "should not run all the
time, only on tags and important builds"; then "1" to approve this check change).

## Decision
- The `kernel-change-needs-lab` check only warns when a PR changes kernel inputs; it no longer
  fails without the `teste:pedido` label.
- The REG-01 battery runs on release tags and important builds (label `teste:pedido` or a
  workflow_dispatch on the tag); the lab may also test a PR by hand when the change needs it.
- Power-plug use stays limited as before (hangs and tests that need a power cut).

## Consequence
DOD-REG-02 ("every kernel-input PR runs REG-01 in CI") becomes "every release tag runs REG-01";
the matrix row is updated in the next matrix PR.

## Artifacts (updated 2026-12-14)
The kernel build is no longer an artifact on PRs: it is handed from `build` to `lab` on the runner
disk (decision 0026, #180), which supersedes the 3-day kernel retention first proposed here. Lab
logs (`logs-<sha>`) are kept 14 days, and their upload no longer fails the lab job while the
account-wide artifact quota is full.
