# 0022 — DOD-STAB-04: compare with the BSP under the same load

Date: 2026-12-11. Decided by: the human (chat, 2026-12-11, "Sim" to the proposal below).

## Context
DOD-STAB-04 required "no critical-trip shutdown; peak ≤ the BSP peak under CPU load (83.8 °C,
finding 0010)". The r10 24 h mixed soak peaked at 90.6 °C (finding 0025). Measured under the same
mixed load, the BSP kernel peaked at 91.3 °C and hung after ~80 min (finding 0026).

## Decision
DOD-STAB-04 acceptance becomes: **no critical-trip shutdown during STAB-01, and the peak is not
above the BSP peak measured under the same load** (finding 0026: 91.3 °C).
The 83.8 °C CPU-only figure stays in finding 0010 as a reference, not as the limit.

## Consequence
r10 meets STAB-04 (90.6 °C ≤ 91.3 °C, no critical trip). The trixie release has every `must` met
or waived.
