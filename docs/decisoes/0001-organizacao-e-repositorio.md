# 0001 — Project and repository organization

Date: 2026-11-29 · Decided by: human (paulojjj)

## Decision

- Repository `paulojjj/sun60i-a733-bringup`, **private** for now.
- Work done by Claude Code agents with separate roles (see `CLAUDE.md`), an independent manager
  and human gates.
- Lab on a **Linux VM** (no Mac involved) with a self-hosted runner.
- Patch queue on a fixed base, not a kernel fork.
- Heavy builds on the self-hosted runner (Actions minutes are limited on a private repo).

## Consequences

- Hosted Actions cost stays low (checks only).
- The VM needs CPU/disk to build the kernel (~20–30 GB free recommended).
- Making it public is a future decision (suggestion: M4).
