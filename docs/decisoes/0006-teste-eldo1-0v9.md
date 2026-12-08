# 0006 — eldo1 (LPDDR5 VDD2L) test at 0.9 V

- **Date:** 2026-11-30, ~12:30
- **Decided by:** human (regulator gate, CLAUDE.md rule 2), answering "Yes" to the question
  "Do you approve the eldo1 test at 0.9 V, which changes the DRAM voltage?"
- **Context:** finding 0008, section "Proof: the DRAM loses bits on the DQ16/DQ18 lines with the radio
  active". boot0 leaves eldo1 at 1.075 V; the schematic (p. 4) and Andre's DTS say 0.9 V
  (finding 0006, decision 0004).

## What was approved

- Lab only and test kernel only: a separate DTB (`/boot/teste/eldo09.dtb`, eldo1
  `min = max = 900000`) in its own extlinux entry (`teste-eldo09`). The default entry, the safe
  kernel and the normal DTB (1.075 V, decision 0004) do not change.
- Measurement: the same memtester pair with radio × without radio, on the same entry, compared with the runs
  at 1.075 V (`mem=2G`).
- Mainline changes the voltage in the AXP318W probe while the DRAM is in use. If the board hangs, the power
  outlet is cycled and the safe kernel remains in the menu.

## What was not approved

Changing the voltage permanently, touching boot0 or other rails, and reporting publicly.

## Update 2026-12-07

The human authorized the 0.9 V lab test again in the chat on 2026-12-07 ("Testar 0,9 V no lab"). Run on the rc6 release kernel `-r4` with a 0.9 V DTB on the test entry. Results in finding 0006 (PR #100). The release kernel stays at 1.075 V.
