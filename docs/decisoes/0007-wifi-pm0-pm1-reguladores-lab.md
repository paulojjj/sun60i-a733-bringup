# 0007 — Reguladores do Wi-Fi (PM0/PM1) no DTS LAB

- **Data:** 30/11/2026, ~06h10
- **Quem decidiu:** humano (gate de regulador, regra 2 do CLAUDE.md), aprovado na conversa depois
  da foto que confirmou a placa V1.10.
- **Contexto:** achado 0008. Com o USB funcionando no mainline LAB, o módulo Wi-Fi não aparecia.
  No BSP, `wifi_power_en` (PM0) e `wifi_chip_en` (PM1) são reguladores fixos always-on, ativos em
  nível alto; esquema V1.10 pág. 13.

## O que foi aprovado

- Só no DTS LAB (`../wt/wifi-k`, kernel de teste): dois `regulator-fixed` — `wifi-power-en`
  em `<&r_pio 1 0>` e `wifi-chip-en` em `<&r_pio 1 1>`, ativos em nível alto, always-on,
  `vin-supply` = dcdc1.
- Resultado: o módulo enumera (`1-1.4 a69c:8d80`), commit 0c4d3bd.

## O que não foi aprovado

Enviar upstream (o envio é outro gate) e mexer em outras trilhas.
