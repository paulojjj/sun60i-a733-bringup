# Decision 0004 — eldo1 (LPDDR5 VDD2L) fixed at 1.075 V in the lab

- **Date:** 2026-11-29
- **Decided by:** human (regulator gate, rule 2 of CLAUDE.md)
- **Issue/PR:** #16 / #17

## Context
The Radxa schematic (page 4, `docs/achados/0006-base-b/71-esquema-p4-eldo-bldo.png`) and Andre's DTS
mark ELDO1 at **0.9 V** (`vcc09-lpddr5`). But the running BSP shows **1.075 V** in
`regulator_summary` (finding 0004). The mainline kernel would lower the DRAM voltage while it is in use.
The divergence is detailed in finding 0006.

## Decision
On the first mainline boot and in lab tests, keep eldo1 at `min = max = 1075000`. This
is done by `patches/0006-LAB-ONLY-cubie-a7a-keep-eldo1-at-1.075V.patch`, which **never goes to
upstream**.

## Pending
Understand why the BSP uses 1.075 V and not the schematic's 0.9 V. After that, report to the DTS
author or drop the LAB-ONLY patch.
