# 0004 — M1: linha de base da Ethernet no kernel BSP

Data: 29/11/2026, 21:16 UTC. Papel **lab**. Issue #5. Branch `t/5-linha-base-bsp`.

- Placa: Radxa Cubie A7A, cartão com a imagem oficial **rsdk-t8** (achado 0003), entrada `seguro`.
- Kernel: `Linux radxa-cubie-a7a 5.15.147-10-a733 #10 SMP PREEMPT Sat Sep 27 11:03:03 UTC 2025`
  (`AW BSP version: cffd11fb11, 2025-09-27`), com `module_blacklist=aic8800_fdrv,aic_load_fw,aic_btusb`.
- Comando: `lab/coleta-bsp.sh`, rodado como root por SSH (só leitura; monta o debugfs se preciso).
- Dados brutos: [`0004-bsp/`](0004-bsp/). Arquivo `NN-*.txt`, citado abaixo como `[NN]`.

## Estado do link

- `ethtool eth0` `[02]`: **1000Mb/s Full**, autonegociação ligada, `PHYAD: 1`, `Transceiver: external`,
  pausa `Symmetric Receive-only`. EEE: **desligado** (o PHY e o parceiro anunciam 100/1000) `[06]`.
- Driver `st_gmac`, versão `Jan_2016` `[04]`; módulos `CONFIG_AW_GMAC=m`, `CONFIG_DWMAC_SUNXI=m`,
  `CONFIG_STMMAC_ETH=m` e `CONFIG_MAXIO_PHY=m` `[50]`.
- Contadores `[03]`: nenhum erro, drop, underflow ou overflow diferente de zero no momento da coleta.
  Foram 109 quadros TX e 84 RX, ou seja, só tráfego de SSH: a coleta foi ~2 min depois do boot.
- Registradores do MAC: `ethtool -d eth0` `[05]`.

## Controlador e PHY

- GMAC0 em `0x04500000` (+ `0x04508000`, tamanho `0x1000`), `compatible = "allwinner,sunxi-gmac-210", "snps,dwmac-5.20"` `[20]`.
  dmesg `[51]`: `User ID: 0x20, Synopsys ID: 0x53`, `DWMAC4/5`, `Using 32 bits DMA width`,
  `Phy use soc fanout`, `RGMII use internal transmit clock`, `Not found delay-maps in dts`.
- GMAC1 em `0x04510000`: `status = "disabled"` (sem segunda porta na A7A).
- PHY: **Maxio MAE0621A** (`phy_id: 0x7b744412`, driver `MAE0621A/B-Q3C(I) Gigabit Ethernet`,
  `phy_has_fixups: 1`) em `stmmac-0:01` `[30]`. O DT o declara como `ethernet-phy-id7b74.4412`, endereço 1.

## Propriedades do nó `ethernet@4500000` (DT do BSP, `[20]`/`[21]`)

| Propriedade | Valor | Leitura |
|---|---|---|
| `phy-mode` | `"rgmii"` | delays **não** ficam no PHY |
| `tx-delay` | `0x0c` (12) | delay de TX no MAC, unidade do driver BSP |
| `rx-delay` | `0x0a` (10) | delay de RX no MAC |
| `aw,soc-phy-clk-en` | (vazio) | a SoC fornece o clock de referência do PHY |
| `clock-names` | `stmmaceth pclk phy ptp_ref` | |
| `assigned-clocks` / `-rates` | clock `phy` → **25 000 000 Hz** | |
| `resets` | `stmmaceth`, `ahb` | |
| `interrupt-names` | `macirq eth_lpi tx0_irq rx0_irq` (SPI 172, 178, 173, 174) | |
| `phy3v3-supply` | `axp8191-dc1sw1` (3,3 V; filha de `dcdc1`) | `[45]` |
| `dwmac3v3-supply` | `axp8191-dc1sw2` (3,3 V, `always-on`) | `[45]` |
| PHY `reset-gpios` | **PH16**, ativo em nível baixo | `<&pio 7 16 1>` |
| PHY `reset-assert-us` / `-deassert-us` | **10 000 µs** / **150 000 µs** | |
| PHY `max-speed` | 1000 | |
| `snps,fixed-burst`, `snps,en-tx-lpi-clockgating`, `snps,axi-config`, `snps,mtl-{rx,tx}-config` | presentes | detalhes no `.dts` `[21]` |

- Pinos `[44]`: **PH0–PH15**, função `rgmii0`, todos de `4500000.ethernet`.
- Clocks `[10]` (árvore do `clk_summary`):
  - `gmac0-phy` em **25 MHz**, habilitado, abaixo de `pll-peri0-150m`
    (`dcxo26M > dcxo > pll-ref > pll-peri0 > pll-peri0-2x > pll-peri0-600m > pll-peri0-300m > pll-peri0-150m`);
  - `gmac0` e `gmac0-mclk` em 26 MHz, filhos de `dcxo`, habilitados;
  - `gmac-ptp` em 24 MHz, filho de `sys24M`;
  - `pll-peri0-25m` existe (25 MHz), mas com `enable_count 0`.

## Relação com as pistas do achado 0001

- **Delays de RGMII:** confirmado que o BSP usa `phy-mode = "rgmii"` com o delay no MAC (`tx-delay = 12`,
  `rx-delay = 10`). O relato do fórum sobre o "valor de fábrica 12" no TX bate com o que está neste DT.
  Mesmo assim, neste BSP o link sobe a 1 Gbps sem erros nos contadores. Falta medir a vazão: o `iperf3`
  da placa para a VM está bloqueado na rede (achado 0003, Passo 3).
- **Clock do PHY:** a SoC gera os 25 MHz do PHY (`aw,soc-phy-clk-en`, "Phy use soc fanout"). Se o
  DT mainline não fizer isso, o PHY fica sem clock.
- **Reset do PHY:** PH16, com os tempos de 10 ms / 150 ms do BSP. É a fonte para a hipótese 3 do 0001.
- **Alimentação:** `dc1sw1` e `dc1sw2` do AXP8191 a 3,3 V. Mexer nisso no DT é gate humano.

## Vazão no BSP (`[60]`, 29/11/2026 21:23 UTC)

O humano pôs a placa na mesma sub-rede da VM. Depois de `nmcli con down/up` pela serial, o DHCP deu
**10.1.50.113** à placa (antes 10.1.91.114; `BOARD_HOST` do `lab.conf` atualizado). O servidor foi o
`iperf3 3.20` da VM (10.1.50.102) e o cliente, o `iperf3 3.9` da placa. Mesmo switch, ping de 0,44 ms.

| Teste | Resultado |
|---|---|
| TCP placa → VM (TX da placa), 30 s | **940 Mbit/s**, 0 retransmissões |
| TCP VM → placa (RX, `-R`), 30 s | **939 Mbit/s**, 19 retransmissões |
| UDP placa → VM, `-b 900M`, 10 s | 900 Mbit/s, perda 92/776 869 (0,012%) |
| UDP VM → placa, `-b 900M -R`, 10 s | 867 Mbit/s, perda 28 886/777 010 (**3,7%**) |
| `ethtool -S eth0` depois dos testes | nenhum erro, drop, underflow ou overflow ≠ 0 |

- O TCP fica no limite prático do gigabit nos dois sentidos. **Esta é a meta de referência para o M3
  no mainline.**
- Perda de 3,7% no UDP de recepção, com os contadores do MAC zerados: provavelmente a pilha ou a CPU
  da placa não acompanham a 900 Mbit/s com um único fluxo, e não um problema de enlace. Não investigado.
- A pendência de rede do achado 0003 (o `iperf3` da placa para a VM não transferia) **sumiu** com as
  duas na mesma sub-rede.

## Pendências

- Leitura dos registradores do PHY por MDIO: fica para o M3, se necessário.

## Anexo: PCIe no BSP (29/11/2026 ~21:30 UTC, `lab/coleta-bsp-pcie.sh`, dados em [`0004-bsp/pcie/`](0004-bsp/pcie/))

- **Nenhum dispositivo PCIe.** O `lspci` mostra só a ponte raiz `00:00.0 PCI bridge [0604]: Device [1f6d:abcd]`
  e nada no barramento 01. Não há `/dev/nvme*`; o `nvme.ko` existe (`CONFIG_BLK_DEV_NVME=m`), mas não carregou.
  Na ponte raiz: `LnkCap 8GT/s x1` e `LnkSta 2.5GT/s (downgraded)`. No dmesg aparece
  `sunxi:pcie-rc-6000000.pcie:[ERR]: Speed change timeout` / `PCIe speed of Gen1`, e o U-Boot já mostrava
  `Link up timeout`. Isso combina com um slot vazio, mas não dá para diferenciar de um link que não treina.
- Nó do DT do BSP (`21-dt-completo.dts`, `pcie@6000000`): `compatible = "allwinner,sunxi-pcie-v300-rc"`,
  `num-lanes = 1`, `max-link-speed = 3`, `phys = <&combo1-pcie-phy>` (combophy `6c00000.serdes`),
  `reset-gpios` **PE13**, `power-gpios` **PE11**, `wake-gpios` **PE12** (flags 0),
  `pcie3v3-supply` = AXP8191 `dcdc1` (3,3 V), `pcie1v8-supply` = `bldo1` (1,8 V). A combophy usa `serdes1v8`.
- Clocks (`30-clk-pcie.txt`): `pcie0-aux` 24 MHz, `pcie0-axi-slv` 400 MHz, `dcxo-serdes0/1` 200 MHz,
  `serdes-phy-cfg` 100 MHz, `its-pcie0-aclk` 26 MHz.
- **Decisão do humano (29/11/2026):** não há adaptador M.2/NVMe, então **o teste de PCIe/NVMe fica para o
  futuro**. Fica esta linha de base sem dispositivo como referência.
