# Rascunho 0001 — pergunta à Radxa sobre a LPDDR5 e o ELDO1

Status: **rascunho, não enviado** (gate humano). Issue #22.
Canal: fórum da Radxa, categoria da Cubie A7A (https://forum.radxa.com). O suporte da Radxa
recomenda o fórum; e-mail tem relatos de não ter resposta.
Antes de enviar: conferir os números com `docs/achados/0006-base-b.md` e
`docs/achados/0004-bsp/45-regulator_summary.txt`.

---

**Título:** Cubie A7A V1.10: which LPDDR5 part is used, and why is ELDO1 (VDD2L) at 1.075 V?

Hi,

I'm working on mainline Linux support for the Cubie A7A (board V1.10, 8 GB LPDDR5) and I have
two questions about the memory.

1. **Which LPDDR5 part is on the board?** The package is marked with a "CA8" logo and
   `AG439301300A3`. I could not match this to any vendor, and boot0 does not print the
   manufacturer ID (MR5). Could you share the vendor and part number, or a datasheet?

2. **What is the correct ELDO1 voltage?** The V1.10 schematic (page 4) labels ELDO1 as
   `VCC09-VDD2L` (0.9 V), and the mainline device tree under review follows that. But with the
   vendor BSP kernel (5.15.147-10-a733), `regulator_summary` shows ELDO1 at **1.075 V**, which
   seems to be set by boot0 during DRAM init (log: `DRAM_VCC set to 560 mv`,
   `DRAM CLK =1800 MHZ`, `DRAM Type =9`). Is 1.075 V intended for this memory (for example
   VDD2L tied to the VDD2H level), or should Linux use 0.9 V?

Knowing this would help us describe the regulator correctly in the upstream device tree,
without risking memory corruption.

Thanks!
