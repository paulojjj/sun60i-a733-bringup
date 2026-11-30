# 0002 — Base do kernel: v7.2.7 + fila do Armbian PR #10712

Data: 29/11/2026 · Proposta por: Claude · **Aprovação humana: pendente (merge deste PR)**

> **Substituída pela [0003](0003-base-sunxi-for-next.md)** (base B: sunxi/for-next + séries upstream),
> se o PR da 0003 for aprovado. A fila `vendor/armbian-pr10712` fica como referência.

## Contexto

Opções avaliadas para a base:

1. **Árvore do Nick A (imagem "Mainline V0.1")** — é um 6.18 próprio
   (`NickAlilovic/allwinner-linux-6.18`) com os drivers do BSP da Allwinner enxertados
   (patches de 330–380 KB de "BSP support files"). Bom para usar, ruim para upstream: as correções
   feitas ali não servem para o kernel oficial.
2. **Mainline + séries do lore via `b4`** — o caminho "puro", mas teríamos que localizar e
   ordenar à mão ~10 séries em versões diferentes, e Ethernet e PCIe não existem em nenhuma delas.
3. **v7.2.7 + fila do Armbian PR #10712** (Alastair D'Silva, out/2026) — 56 patches em estilo
   upstream que já reúnem as séries do lore **e** trazem Ethernet A733 (GMAC210 em
   `dwmac-sun55i`, com extensão de TX-delay), PCIe (combo PHY + DesignWare), AXP318W, MMC, UART,
   DMA, térmico e o `sun60i-a733.dtsi`. Validado pelo autor na Orange Pi 4 Pro (mesmo SoC).

## Decisão

Opção 3: Linux **v7.2.7** + 52 patches do PR #10712 (excluídos NPU, crypto, defconfig e o import
de BSP em massa), com a config Armbian edge 7.2 como ponto de partida.
Verificado em 29/11/2026: os 52 patches aplicam limpos sobre v7.2.7.

## Consequências

- O trabalho do projeto muda de "escrever drivers" para **descrever a Cubie A7A** (device tree da
  placa) e **validar** Ethernet/PCIe nela. Isso reduz muito o M3 e o M5.
- O primeiro patch nosso será `sun60i-a733-cubie-a7a.dts`. Ele inclui **reguladores do AXP318W
  e tensões** → é gate humano: cada valor precisa vir do esquema da Radxa / DT do BSP e ser
  conferido pelo gerente e por você antes do primeiro boot.
- O boot continua pelo U-Boot de fábrica da Radxa (kernel seguro). U-Boot/TF-A mainline do PR
  ficam para depois do M2.
- Contribuição natural: `Tested-by` e o DTS da Cubie A7A para o autor do PR e para as listas.
- Revisar a fila quando o PR for atualizado (`scripts/import-armbian-pr.sh`).
