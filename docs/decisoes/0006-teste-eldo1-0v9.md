# 0006 — Teste do eldo1 (VDD2L da LPDDR5) a 0,9 V

- **Data:** 30/11/2026, ~12h30
- **Quem decidiu:** humano (gate de regulador, regra 2 do CLAUDE.md), respondendo "Sim" à pergunta
  "Aprova o teste do eldo1 em 0,9 V, que mexe na tensão da DRAM?"
- **Contexto:** achado 0008, seção "Prova: a DRAM perde bits nas linhas DQ16/DQ18 com o rádio
  ativo". O boot0 deixa o eldo1 em 1,075 V; o esquema (pág. 4) e o DTS do Andre dizem 0,9 V
  (achado 0006, decisão 0004).

## O que foi aprovado

- Só no lab e só no kernel de teste: DTB separado (`/boot/teste/eldo09.dtb`, eldo1
  `min = max = 900000`) numa entrada própria do extlinux (`teste-eldo09`). A entrada padrão, o
  kernel seguro e o DTB normal (1,075 V, decisão 0004) não mudam.
- Medição: o mesmo par memtester com rádio × sem rádio, na mesma entrada, comparado com as rodadas
  a 1,075 V (`mem=2G`).
- O mainline muda a tensão no probe do AXP318W com a DRAM em uso. Se a placa travar, a tomada
  religa e o kernel seguro continua no menu.

## O que não foi aprovado

Mudar a tensão de forma permanente, mexer no boot0 ou em outros trilhos, e relatar publicamente.
