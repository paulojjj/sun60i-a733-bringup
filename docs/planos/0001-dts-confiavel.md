# Plano 0001 — DTS confiável da Cubie A7A

Issue: #22 (relacionada: #6). Criado em 30/11/2026.

## Objetivo

Um DTS em que **cada propriedade tem fonte citada e foi conferida por duas fontes independentes**,
ou por uma medição na placa. Nada entra no DTS sem essa conferência.

Fontes aceitas (ver `docs/fontes.md`): esquema da Radxa, DT do BSP, estado do BSP em execução
("retrato"), datasheets dos componentes, manual do A733, séries revisadas na lista e teste/medição.

## Fase 0 — Ferramentas

1. `lab/retrato.sh` (só leitura): árvore carregada (`dtc -I fs /proc/device-tree`), pinctrl,
   `clk_summary`, `regulator_summary`, GPIOs, interrupções, `iomem`, `lsusb`. Roda igual no BSP e
   no mainline.
2. Comparador BSP × mainline: o que difere e o que só existe em um dos lados.
3. Tabela de rastreabilidade (`docs/achados/0009-auditoria-dts.md`): uma linha por nó/propriedade,
   colunas fonte 1, fonte 2, datasheet, situação (ok / diverge / falta / não verificável), evidência.
4. Biblioteca de fontes (`docs/fontes.md`): documento, revisão, origem, hash, público ou não, e o
   que ele embasa. Documentos sob NDA ou vazados **não** entram no repositório, só a referência e
   o hash; patches upstream não podem depender deles.
5. Identificar os chips montados. Falta a **memória LPDDR5**: pedir foto das gravações ao humano.

## Fase 1 — Auditoria do DTS atual

- Antes: o pesquisador confere se a v7 do Enzo saiu e o que corrige.
- Ordem: alimentação (reguladores, `vcc-*-supply`) → pinos e GPIOs → clocks → periféricos.
- Regra: valor elétrico (tensão, tempo, atraso) só fica "ok" dentro da faixa do datasheet.
  Datasheet discordando do BSP/esquema vira divergência a investigar, não vence sozinho.

## Fase 2 — Correções conhecidas

| Item | Ação | Gate humano |
|---|---|---|
| vcc-pk-supply (ALDO1 3,3 V; esquema diz BLDO1 1,8 V) | Adotar a v7 do Enzo | Não, se só trocar a série |
| eldo1 (DTS 0,9 V; boot0 1,075 V) | Datasheet da LPDDR5 primeiro; depois teste com `memtester` | **Sim** (tensão) |
| Divergências da Fase 1 | Uma issue por divergência | Regulador/tensão: sim |

Hipótese a confirmar no datasheet (não é fato): no padrão LPDDR5, VDD2H ≈ 1,05 V e VDD2L ≈ 0,9 V,
e algumas memórias permitem ligar VDD2L ao VDD2H — o que explicaria os 1,075 V do boot0.

## Fase 3 — Adições, por prioridade

1. Wi-Fi: PM0 (chave de alimentação) e PM1 (WL-REG-ON) no padrão do mainline (regulador fixo +
   sequência de energia). Fontes: esquema V1.10, DT do BSP, achado 0008. **Gate humano.**
2. PCIe/NVMe: série do Alastair D'Silva (M5).
3. Extras que o esquema mostrar (LEDs, botões, sensores): levantar e o humano escolhe.
4. Frequência da CPU (tabela de frequência/tensão). **Gate humano.**

Entrada de cada item: esquema + BSP de acordo, teste na placa, `dtbs_check` sem aviso novo.

## Fase 4 — Revisão do bring-up com o DTS novo

Pedido do humano (30/11/2026): muitos ajustes do lab foram feitos quando o DTS ainda tinha
lacunas. Com o DTS completo, cada um deve ser **retestado sem o ajuste**: fica o que ainda for
necessário (com o motivo), e sai o resto.

| ajuste | onde | por que existe | como saber se ainda é preciso |
|---|---|---|---|
| `USB3P1_BGR = 0x00030010` e soft reset host-only do DWC3 | hacks LAB em `core.c` (`../wt/wifi-k`) | sem eles o DWC3 não subia ("not a DesignWare") ou o xHCI travava no HCRST | rebasear sobre a série USB 3 do Alastair; tirar um hack de cada vez |
| Driver do Combo PHY do Armbian (`..._LAB`) | `../wt/wifi-k` | pipe clock do USB 3 | trocar pelo driver da série do Alastair |
| Wi-Fi dependente do DWC3 | DTS LAB | o hub (e o Wi-Fi atrás dele) fica no par USB2 do DWC3 | ver se EHCI/OHCI + VBUS (patch da Fase 3) bastam para o hub e o Wi-Fi, sem o DWC3 |
| Kernel KASAN | `/boot/teste` | diagnóstico da corrupção (achado 0008) | voltar ao kernel normal; a causa era RF |
| `0006-LAB-ONLY` eldo1 1,075 V | `patches/` | DTS do Andre usa 0,9 V | resposta da Radxa (rascunho 0001) |
| Entradas `mem=`, `slub_debug`, `eldo09` no extlinux | placa | testes da corrupção | remover as que não servirem mais |
| `lab,dma-32bit` | kernel #11 | hipótese descartada | remover |
| Watchdog do systemd (`RuntimeWatchdogSec=15`) | `prep-placa.sh` | M0 | conferir com o nó do watchdog no DTS |

Saída: achado com a tabela "antes × depois" e a lista dos ajustes que viram patch ou somem.

## Fase 5 — Validação

`dtbs_check` e `checkpatch --strict` limpos; regressão no lab (boot, serial, Ethernet, USB,
Wi-Fi) a cada mudança; retrato mainline × BSP sem diferença inexplicada; revisão do gerente.

## Fase 6 — Comunidade

Rascunhos (papel upstream) para Enzo/Andre: divergências (eldo1, Wi-Fi) e patches das adições.
Envio só pelo humano.

Ordem combinada (30/11/2026): a revisão humana dos patches (VBUS, watchdog, THS…) e o relato
à Radxa ficam para o fim do DTS, nesta fase.
