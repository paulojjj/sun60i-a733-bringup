# 0013 — Agents may send kernel e-mail with the human's express authorization

- **Date:** 2026-12-06
- **Status:** accepted (requested by the human in the chat)
- **Issue:** #34

## Context

Rule 4 of `CLAUDE.md` said no agent sends e-mail (`git send-email`, `b4 send`). On 2026-12-06 the
human asked an agent to send the reviewed stmmac fix (`patches/0007`, issue #20) and then asked to
change the rule.

## Decision

An agent may send an e-mail to a kernel list only after the human has reviewed the exact final
e-mail (patch files, recipients, subject, version) and has given an express authorization for that
specific e-mail in the chat. Each authorization covers one e-mail: new versions, replies to
reviewers and any other e-mail need a new review and a new authorization. The authorization and the
lore link are recorded in the issue. Posting on forums or anywhere else public is still not done by
agents. Sending stays a human gate (rule 2): the gate is now met by the express authorization.

## Consequences

- `CLAUDE.md` rules 2 and 4, `.claude/agents/upstream.md` and `docs/SPEC.md` (sections 3, 6 and 7) are updated.
- The human's `Signed-off-by` still requires the human's review of the patch (decision 0009).
