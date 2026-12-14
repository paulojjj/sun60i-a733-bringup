# 0023 — Base: v7.4-rc6 + sunxi/for-next c9700803 (A733 and Cubie A7A DT upstream)

Date: 2026-12-13. Decided by: the human (chat, 2026-12-13: "Sim" to start the rebase on a branch,
"ok" to take r11 to main).

## Context
sunxi/for-next moved from 4ea3d6cc to c9700803. The new commits include the A733 SoC dtsi, the
Radxa Cubie A7A/A7S/A7Z DTs and bindings, the A733 UART binding and the PCK-600 power domain node
(sunxi/dt-for-7.5). Until now the board DT came from the external series v7 (series.txt item 9).

## Decision
- `vendor/sunxi-for-next/` is regenerated from sunxi/for-next c9700803: the 72 non-merge commits
  after v7.4-rc1 (`git format-patch --topo-order --no-merges v7.4-rc1..c9700803`, minus the
  merge abcb290 that a shallow clone lists as a plain commit). `vendor/sunxi-for-next.ref` =
  c9700803. BASE_REF stays v7.4-rc6.
- series.txt item 9 (DT series v7) is dropped: merged upstream.
- series.txt item 6 (8250_dw A733 UART) keeps patches 1, 2 and 4; the binding (3/4) is upstream.
- `patches/0006` (LAB-ONLY eldo1 1.075 V, decision 0019): context rebased only, same voltage.
- `profiles/release/patches/0013` (USB 3.0 DT): no longer adds the pck600 node (upstream now).
- The release kernel built on this base is r11 (finding 0027). It also takes the upstream `vcc-dram` range (see below).

## DRAM supply range (found after the build)
The only difference between the r10 and r11 board DTBs is `dcdc7` (`vcc-dram`)
`regulator-max-microvolt`: 1.10 V in the v7 series, 1.12 V in the sunxi/for-next version (min
1.05 V in both). The voltage the board runs at does not change (1.08 V, set by boot0, no consumer
requests another). The human chose to follow sunxi (chat, 2026-12-13: "pode usar da sunxi"):
the upstream range is kept, no local override.
