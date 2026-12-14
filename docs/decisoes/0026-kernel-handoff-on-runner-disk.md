# 0026 — Hand the kernel build from build to lab on the runner disk

Date: 2026-12-14. Decided by: the human (chat, 2026-12-14: keep the builds locally for now instead
of the GitHub artifact storage). Issue #179.

## Context
Private-repo artifacts count against the account-wide Actions storage quota (0.5 GB on GitHub
Free). Uploading the full `out/` as `kernel-<sha>` on every PR push filled it, and Build e lab
started failing at the upload step ("Artifact storage quota has been hit", run #231).

## Decision
- `build` and `lab` run on the same self-hosted runner (`lab-vm-alpine`), so `build` copies `out/`
  to `$HOME/a733-builds/<sha>` and `lab` copies it from there. Folders older than 3 days are pruned.
- `kernel-<sha>` is uploaded as an artifact only for workflow_dispatch on a tag (release builds).
- `logs-<sha>` stays an artifact (small, linked from the PR comment).
- The repository artifact retention setting is 1 day (set by the human on 2026-12-14), which caps
  any `retention-days` in the workflows.

## Consequence
If `build` and `lab` ever run on different runners, the handoff needs a shared folder or rsync.
A lab re-run more than 3 days after its build fails with a clear error and needs a new build.
