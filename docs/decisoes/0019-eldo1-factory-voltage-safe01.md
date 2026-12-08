# 0019 — eldo1 back to the factory 1.075 V: follow DOD-SAFE-01

- **Date:** 2026-12-08
- **Decided by:** the human, in the chat on 2026-12-08. Asked whether to waive DOD-SAFE-01 ("only
  factory voltages") for eldo1 at 0.9 V (decision 0018), they answered **"siga safe-01"** (follow
  SAFE-01).
- **Context:** the manager would not count SAFE-01 as met with eldo1 at 0.9 V (PR #143): the release
  kernel ran eldo1 at 0.9 V while the BSP/boot0 value is 1.075 V (`logs/20261208-032441-seguro-retrato`
  vs `logs/20261208-032713-04667ef60d33`, finding 0009).

## Decision

- The eldo1 part of decision 0018 is superseded: `patches/0006` pins eldo1 at **1.075 V** again
  (the boot0/BSP value, as in decision 0004). The other parts of 0018 (KERN-04, BT-01) stand.
- No SAFE-01 waiver: the release kernel uses factory voltages only.

## Consequences

- The 0.9 V lab results (finding 0006) stay as data for a future upstream discussion (#64, Radxa
  forum thread 31924).
- A new release kernel (r7) carries the change; SAFE-01 is re-measured on it with `retrato.sh`.
