# Biblioteca de fontes do DTS

Toda fonte usada para justificar um valor do DTS. Plano: `docs/planos/0001-dts-confiavel.md`.
Documentos sob NDA ou de origem duvidosa: só referência e hash, nunca o arquivo no repositório.

## Chips montados na placa

| Componente | Identificação | Como foi identificado | Datasheet |
|---|---|---|---|
| SoC | Allwinner A733 | — | a buscar |
| Memória | LPDDR5, 8 GiB, 1800 MHz (**fabricante e modelo desconhecidos**) | Log do boot0 (`docs/achados/0003-m0-lab.md`) | **falta foto da gravação** |
| PMIC | X-Powers AXP318W | Esquema V1.10; DTS da série v6 | a buscar |
| PHY Ethernet | Maxio MAE0621A, ID `0x7b744412` | ID lido no MDIO (BSP); `patches/0005` | a buscar |
| Wi-Fi | AICSemi AIC8800D80 (USB `a69c:8d80` → `a69c:8d81` após firmware) | `lsusb` (`docs/achados/0008-wifi-bsp/`) | a buscar |
| Hub USB 2.0 | USB `1a40:0101` (Terminus Technology; modelo provável FE1.1s, a confirmar na foto) | `lsusb` (`docs/achados/0008-wifi-bsp/`) | a buscar |

## Documentos

| Documento | Revisão | Origem | SHA-256 | Público | Embasa |
|---|---|---|---|---|---|
| Esquema Radxa Cubie A7A | V1.10 | https://dl.radxa.com/cubie/a7a/docs/hw/radxa_cubie_a7a_v1.10_schematic.pdf | a registrar | sim | ligações, GPIOs, reguladores |
| DT do BSP (extraído da placa) | kernel BSP 5.15.147 | `docs/achados/0004-bsp/21-dt-completo.dts` | — | sim | registradores, IRQs, tempos de reset |
| Retrato do BSP em execução | 29/11/2026 | `docs/achados/0004-bsp/` | — | sim | tensões, clocks e pinos reais |
