# 0010 — Portar o suporte ao sensor de temperatura (THS) do A733

- **Data:** 30/11/2026
- **Quem decidiu:** humano (gate "começar a portar um driver do BSP", regra 2 do CLAUDE.md):
  "vamos portar: é importante".
- **Contexto:** achado 0009. O `sun8i_thermal` do mainline não tem A523 nem A733. Sem leitura de
  temperatura não há zonas térmicas nem, depois, a ventoinha (PL9, `pwm-fan` no BSP).

## O que foi decidido

- Não portar o `sunxi_thermal.c` do BSP inteiro. Fazer o A733 como variante do `sun8i_thermal`
  **sobre a série upstream do A523** (Mikhail Kalashnikov, v6,
  https://patch.msgid.link/20260913145527.18148-1-iuncuim@gmail.com). Os valores (fórmula, offsets
  do efuse, sensores) vêm do BSP, com a fonte citada. Issue #25.
- O envio continua sendo gate humano. A revisão humana fica para o fim do DTS (plano 0001, Fase 6).
