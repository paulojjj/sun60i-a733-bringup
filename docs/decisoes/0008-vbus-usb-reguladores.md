# 0008 — Reguladores de VBUS das portas USB-A (PL2/PM5)

- **Data:** 30/11/2026, ~18h30
- **Quem decidiu:** humano (gate de regulador, regra 2 do CLAUDE.md), aprovado na conversa.
- **Contexto:** achado 0009, Fase 1. No mainline o PM5 fica desligado e, com o pull-down de
  100 kΩ do EN do U5 (esquema V1.10 pág. 14), a USB-A de cima e o J4 ficam sem 5 V.

## O que foi aprovado

- Testar no lab, só no kernel de teste (entrada `teste-usbvbus`, DTB separado), dois
  `regulator-fixed` de 5 V: `vcc5v0-usb30-otg` (PL2) e `vcc5v0-usb20` (PM5), ativos em nível alto,
  como `vbus-supply` do `usbphy`, com EHCI1/OHCI1 ligados.
- Preparar o patch upstream (`patches-lab/usb-vbus/`).

## O que não foi aprovado

O envio às listas (gate separado; o humano revisa e envia).

## Nota (revisão do PR #24)

O regulador do PM5 (`vcc5v0-usb20`) fica `regulator-always-on`, sem consumidor: as portas que ele
alimenta ficam atrás do hub FE1.1s, que não tem nó no DT. O do PL2 é o `usb1_vbus-supply` do
`usbphy`.
