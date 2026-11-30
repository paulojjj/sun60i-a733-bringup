# Decisão 0004 — eldo1 (LPDDR5 VDD2L) fixo em 1,075 V no lab

- **Data:** 29/11/2026
- **Quem decidiu:** humano (gate de regulador, regra 2 do CLAUDE.md)
- **Issue/PR:** #16 / #17

## Contexto
O esquema da Radxa (pág. 4, `docs/achados/0006-base-b/71-esquema-p4-eldo-bldo.png`) e o DTS do
Andre marcam o ELDO1 em **0,9 V** (`vcc09-lpddr5`). Mas o BSP em execução mostra **1,075 V** no
`regulator_summary` (achado 0004). O kernel mainline baixaria a tensão da DRAM com ela em uso.
A divergência está detalhada no achado 0006.

## Decisão
No primeiro boot do mainline e nos testes do lab, manter o eldo1 com `min = max = 1075000`. Isso
é feito pelo `patches/0006-LAB-ONLY-cubie-a7a-keep-eldo1-at-1.075V.patch`, que **nunca vai para
upstream**.

## Pendente
Entender por que o BSP usa 1,075 V e não os 0,9 V do esquema. Depois disso, reportar ao autor do
DTS ou retirar o patch LAB-ONLY.
