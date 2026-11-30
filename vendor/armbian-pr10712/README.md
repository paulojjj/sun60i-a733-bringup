# Fila de patches do Armbian PR #10712

- Origem: https://github.com/armbian/build/pull/10712
  (Alastair D'Silva, "sun60iw2: Add Allwinner A733 SoC and Xunlong Orange Pi 4 Pro support")
- Commit importado: `3db140c9fa4b6292723f19ab053095516ae0ae41` (7/out/2026)
- Diretório de origem: `patch/kernel/archive/sun60iw2-7.2/`
- Base: Linux **v7.2.7** (stable)
- Importado em 29/11/2026. Os 52 patches aplicam limpos sobre v7.2.7 (`git am --3way`).

São, em sua maioria, as séries do A733 que estão em revisão nas listas do kernel (clocks/CCU,
RTC, pinctrl, DMA, UART, AXP318W, MMC, térmico) mais drivers de Ethernet (GMAC210 via
`dwmac-sun55i`, com extensão de TX-delay) e PCIe (combo PHY Cadence + controlador DesignWare).
A autoria original fica nos cabeçalhos `From:` de cada patch (GPL-2.0).

## Excluídos de propósito

| Patch | Motivo |
|---|---|
| 0052 crypto CE v5 | fora do escopo |
| 0053 NPU VIP9000 | fora do escopo (1,3 MB) |
| 0055 orangepi4pro_defconfig | usamos `config/` |
| 0056 import de plataforma Allwinner | BSP em massa (2,4 MB), fora do estilo upstream |

## Atualizar

Não edite estes arquivos. Para trazer uma versão nova do PR, use
`scripts/import-armbian-pr.sh <commit>` num PR próprio (mudança de base = gate humano).
