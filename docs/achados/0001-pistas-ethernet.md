# 0001 — Pistas iniciais sobre a Ethernet (antes do M1)

Data: 29/11/2026. Fonte: relatos de usuários (não verificados por nós). Servem para orientar o
M1/M3, não como fato confirmado.

## Relatos no mainline 6.18

- A7S: Ethernet onboard subiu só a **100 Mbps** (fórum Armbian, 9/out/2026).
- A7A: falhas de **reset do DMA** e "Hw setup failed" (fórum Armbian, 20/set/2026).
- Maio/2026: link oscilando e sem ping num build 6.18.19; depois se viu que o driver não estava
  habilitado no config, que foi corrigido pelo Nick A.

## Relato no BSP 6.6

- awesome-radxa-a733: a NIC gigabit precisa de ajuste no **tx-delay do RGMII**; o valor de
  fábrica `12` corrompe os quadros transmitidos (PPPoE não completa a descoberta).
- Rabs9/radxa-cubie-a7a-kernel anuncia um "gigabit ethernet fix" no 6.6.98.

## Hipóteses para o M3 (a testar, uma por vez)

1. Delay RGMII de TX/RX errado no DT mainline (ou `phy-mode` `rgmii` vs `rgmii-id`).
2. Clock da Ethernet (EMAC/GMAC, 125 MHz / ref. do PHY) com pai ou frequência diferente do BSP
   — depende da série de CCU em revisão.
3. Reset/alimentação do PHY (GPIO de reset, `phy-supply`) ausente ou com tempo errado.
4. Registrador de configuração (syscon) do GMAC com valor diferente do BSP.

## Primeira coleta no M1

No BSP e no mainline: `dmesg`, `ethtool eth0`, `ethtool -S eth0`, `/sys/kernel/debug/clk/clk_summary`,
`/proc/device-tree/.../ethernet@*` (todas as propriedades), ID do PHY (`/sys/bus/mdio_bus/devices/*/phy_id`).
