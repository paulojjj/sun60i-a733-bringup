# Biblioteca de fontes do DTS

Toda fonte usada para justificar um valor do DTS. Plano: `docs/planos/0001-dts-confiavel.md`.
Documentos sob NDA ou de origem duvidosa: só referência e hash, nunca o arquivo no repositório.

## Chips montados na placa

| Componente | Identificação | Como foi identificado | Datasheet |
|---|---|---|---|
| SoC | Allwinner A733, gravação `MX-HN3` / `R2269AA C5FF2` | Foto (`docs/fontes-fotos/frente.jpg`) | a buscar |
| Memória | LPDDR5, 8 GiB, 1800 MHz. Gravação: logotipo "CA8" + `AG439301300A3` + código 2D (confirmado no zoom, `memoria-zoom.png`). **Fabricante não identificado** (busca na web sem resultado) | Foto (`frente-memoria-phy.jpg`); log do boot0 (`docs/achados/0003-m0-lab.md`) | **falta identificar** |
| PMIC | X-Powers AXP318W, `QB022BA 9C51` | Foto; esquema V1.10 | a buscar |
| PHY Ethernet | Maxio MAE0621A-Q3C, lote 2443, ID `0x7b744412`; cristal de 25 MHz ao lado | Foto; ID lido no MDIO (BSP); `patches/0005` | a buscar |
| Wi-Fi/BT | Módulo **Quectel FCU760K** (`FCU760KAAMD`, FCC ID `XMR2023FCU760K`), com o AIC8800D80 dentro (USB `a69c:8d80` → `a69c:8d81`) | Foto; `lsusb` (`docs/achados/0008-wifi-bsp/`) | manual de hardware da Quectel, a buscar |
| Hub USB 2.0 | **Terminus FE1.1s** (`1a40:0101`), cristal de 12 MHz; fica no verso | Foto (`verso-hub-codec.jpg`); `lsusb` | a buscar |
| Flash SPI | **Winbond W25Q64JW** (`25Q64JWIQ`, 64 Mbit, 1,8 V), lote 2448 | Foto | a buscar. Gravar nela é gate humano |
| Codec de áudio | X-Powers AC101, no verso | Foto; regulador `vcc-ac101-codec` (aldo5) | a buscar |
| Conectores sem chip | módulo eMMC, módulo UFS, CSI, DSI, PCIe (FPC), ventoinha, RTC, PoE, botões POWER e UBOOT | Foto | — |

## Documentos

| Documento | Revisão | Origem | SHA-256 | Público | Embasa |
|---|---|---|---|---|---|
| Esquema Radxa Cubie A7A | V1.10 | https://dl.radxa.com/cubie/a7a/docs/hw/radxa_cubie_a7a_v1.10_schematic.pdf | a registrar | sim | ligações, GPIOs, reguladores |
| DT do BSP (extraído da placa) | kernel BSP 5.15.147 | `docs/achados/0004-bsp/21-dt-completo.dts` | — | sim | registradores, IRQs, tempos de reset |
| Fotos da placa V1.10 (frente/verso) | 30/11/2026 | `docs/fontes-fotos/` | no próprio arquivo | sim | identificação dos chips |
| Retrato do BSP em execução | 29/11/2026 | `docs/achados/0004-bsp/` | — | sim | tensões, clocks e pinos reais |
