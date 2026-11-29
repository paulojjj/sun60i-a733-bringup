# 0005 — Rascunho do DTS da Radxa Cubie A7A (M2, issue #6)

Data: 29/11/2026. Papel **kernel-dev**. Branch `t/6-dts-cubie-a7a`.
Base: v7.2.7 + fila `vendor/armbian-pr10712` (`work/linux` @ `0dd2a4788`).

> **GATE HUMANO — o boot está bloqueado.** O DTS descreve reguladores do PMIC. Ninguém (nem o
> lab) inicia a placa com ele antes de o humano revisar a [tabela de reguladores](#reguladores)
> e responder às [perguntas](#perguntas-para-o-humano).

## O que foi feito

- `patches/0001-dt-bindings-arm-sunxi-add-radxa-cubie-a7a.patch`: compatible `radxa,cubie-a7a`
  em `Documentation/devicetree/bindings/arm/sunxi.yaml` (sem ele, o `dtbs_check` reclama do nó raiz).
- `patches/0002-arm64-dts-allwinner-add-radxa-cubie-a7a.patch`: `sun60i-a733-cubie-a7a.dts` e a
  entrada no `Makefile` de `dts/allwinner`.
- Os dois com `Assisted-by: Claude:claude-opus-5-5 [Claude Code]`, sem `Signed-off-by`.

Escopo mínimo: console, microSD (rootfs), PMIC só com os trilhos de 3,3 V necessários e GMAC0.
Ficam de fora: USB, PCIe, Wi-Fi/BT (AIC8800 **USB**, achado 0003), LEDs, EEPROM, RTC, áudio, HDMI.

Fontes usadas e como são citadas:

| Sigla | Fonte |
|---|---|
| `BSP-DT:N` | `docs/achados/0004-bsp/21-dt-completo.dts`, linha N (DT ao vivo do BSP Radxa rsdk-t8, 5.15.147-10-a733) |
| `REG:N`, `PIN:N`, `CLK:N` | `0004-bsp/45-regulator_summary.txt`, `44-pinmux.txt`, `10-clk_summary.txt`, linha N |
| `ESQ pX` | Esquema Radxa Cubie A7A **v1.10** (público: <https://dl.radxa.com/cubie/a7a/docs/hw/radxa_cubie_a7a_v1.10_schematic.pdf>), página X. Recortes em [`0005-dts/`](0005-dts/) |
| `DTSI:N` | `arch/arm64/boot/dts/allwinner/sun60i-a733.dtsi` da fila, linha N |
| `Andre` | Andre Przywara, "[PATCH 2/2] arm64: dts: allwinner: add Radxa Cubie A7A board", 26/11/2026 |
| `Jerome` | Jerome Brunet, cover da série net-next v3 "allwinner-a733-gmac-support", 23/09/2026 (testada na A7A) |

## AXP318W × AXP8191: é o mesmo chip

Conclusão: **é o mesmo PMIC**. No DTS, use `compatible = "x-powers,axp318w"`.

1. O esquema da placa nomeia a peça como **AXP318-WBBGA**: a página 4 se chama "04 POWER AXP318"
   (ESQ p2, índice; ESQ p4, símbolos UP1A/UP1B).
2. O DT do BSP diz `board = "A733\0A733-CUBIE-A7A-AXP318"` (BSP-DT:9), mas o nó do PMIC usa
   `compatible = "x-powers,axp8191"` no endereço `0x36` (BSP-DT:1854, 1857). "AXP8191" é só o nome
   no código da Allwinner.
3. Yixun Lan, U-Boot, "[PATCH 10/11] pmu: axp318w: implement pmic/regulator support"
   (16/11/2025): *"The PMIC is also known as AXP819 in vendor pmu code"*, verificado na *Radxa Cubie
   A7A*, I2C padrão `0x36`, compatible `x-powers,axp318w`.
4. A topologia é idêntica. O BSP tem 9 DCDC, `dc1sw1/2`, 6 ALDO, 5 BLDO, 5 CLDO, 6 DLDO e 6 ELDO
   (BSP-DT:1999-2364). O driver da fila tem 9 DCDC, `swout1/2` e 28 LDOs
   (`drivers/regulator/axp20x-regulator.c:912-1010`).
5. A fila só reconhece `x-powers,axp318w` (`drivers/mfd/axp20x-i2c.c:69`; binding
   `x-powers,axp152.yaml:106`). **Não existe** `x-powers,axp8191` no mainline. O DTS da Orange Pi
   4 Pro da fila (`0dd2a4788`) usa `axp8191`, então lá o PMIC **não faz probe**. Não copiamos isso.

Correspondência de nomes: `dc1sw1` (BSP) = `swout1` (mainline/esquema) e `dc1sw2` = `swout2`.

## Reguladores

### Descritos no DTS

Política: só os trilhos de que algum periférico habilitado precisa, todos `regulator-always-on` e
**sem `regulator-min/max-microvolt`**. Sem restrição de tensão, o núcleo de reguladores nunca
escreve tensão: falta a permissão `REGULATOR_CHANGE_VOLTAGE`, e `apply_uV` só vale com min == max.
Fica a tensão que o boot0/U-Boot programou. Os nomes vêm do patch do Andre, que por sua vez os tirou
do esquema.

| Nó no DTS | `regulator-name` | Restrição no DTS | Tensão esperada | Consumidores | Fonte | Origem |
|---|---|---|---|---|---|---|
| `dcdc1` | `vcc-wifi-hub-pci-gpio-led` | nenhuma, `always-on` | 3,3 V | pai de `swout1`/`swout2`, VCC-WIFI, 3V3 do conector | BSP-DT:2102-2111 (`axp8191-dcdc1`, 1,0–3,8 V, always-on); REG:28 (**3300 mV**); ESQ p4 ("DCDC1 3.3V/1A → VCC-WIFI") | tensão **do BSP** (medida); restrição: nenhuma |
| `swout1` | `vcc-pd-pj-lcd-ephy` | nenhuma (chave), `always-on` | 3,3 V (= dcdc1) | PHY Ethernet (`phy-supply` do GMAC0), VCC33-LCD, VCC-PD/PJ | BSP-DT:2129-2133 (`dc1sw1`, `swin-supply` = dcdc1); BSP-DT:2943 (`phy3v3-supply`); REG:31-32; ESQ p4 (SWOUT1 → VCC33-LCD); ESQ p18 (SWOUT1 → R115 0R → VCC3V3_PHY → R178 0R → VCCIO_PHY) | **do BSP** + esquema |
| `swout2` | `vcc-io-sd-emmc-ph-usb` | nenhuma (chave), `always-on` | 3,3 V (= dcdc1) | microSD (`vmmc-supply`), banco PH (`vcc-ph-supply`), VCC-IO, eMMC | BSP-DT:2302-2307 (`dc1sw2`, always-on); BSP-DT:4260 (`vmmc-supply`), BSP-DT:2964 (`dwmac3v3-supply`); REG:33-37; ESQ p4 (SWOUT2 → VCC-CARD, VCC-3V3, VCC-eMMC, RP242 → VCC-PH, VCC-IO); ESQ p7 (VCC-PH via R196 0R) | **do BSP** + esquema |

Por que isto funciona sem restrição (lido no código da fila):

- As chaves `swout1/2` não têm operação de tensão própria. O driver liga a fonte delas ao
  `regulator-name` do `dcdc1` (`axp20x-regulator.c:1955-1962` e `2010-2016`), então a tensão
  lida delas é a do `dcdc1`.
- MMC: a máscara OCR sai da tensão atual (3,3 V → 3,2–3,4 V). Depois, `regulator_set_voltage()` num
  regulador sem permissão de mudar tensão retorna sucesso sem escrever nada, se a tensão atual já
  estiver na faixa pedida (`drivers/regulator/core.c`, `regulator_set_voltage_unlocked`).
  Também por isso o `dcdc1` **nunca** pode receber faixa larga: se recebesse, o MMC poderia baixá-lo.
- pinctrl: com `vcc-ph-supply`, o modo de tensão do banco PH fica em 3,3 V
  (`pinctrl-sunxi.c:725-755`, variante `BIAS_VOLTAGE_PIO_POW_MODE_SEL`).

### Não descritos (o kernel não mexe)

Um regulador do AXP318W **sem nó no DT** é registrado sem restrições. Fica sem permissão de mudar
tensão ou estado, e o `regulator_late_cleanup` o ignora: não desliga nem muda nada. Os valores
abaixo são de referência, para a decisão humana, e **não estão no DTS**.

| Trilho | Tensão no BSP (REG) | Função (ESQ p4) | Restrição no patch do Andre |
|---|---|---|---|
| dcdc2 | 800 mV (REG:38) | VDD-SYS/DRAM/VE/COMB | 0,8 V fixa |
| dcdc3 | 800 mV (REG:43) | VDD-CPUB (A76) | 0,8–1,05 V + `cpu-supply` |
| dcdc4 | 800 mV (REG:46) | VDD-GPU | 0,8–0,96 V |
| dcdc5 | 800 mV (REG:49) | VDD-CPUL (A55) | 0,8–1,05 V + `cpu-supply` |
| dcdc6 | 560 mV (REG:52) | VCC-DRAML/VDDQ | 0,5–0,6 V |
| dcdc7 | 1080 mV (REG:54) | VCC-DRAM | 1,05–1,1 V |
| dcdc8 | 1200 mV (REG:56) | VCC-UFS-IO | 1,2 V |
| dcdc9 | 1240 mV (REG:60) | ELDO-INPUT | 1,24–1,26 V |
| aldo1 | 3300 mV (REG:62) | VCC-PL, USB | 3,3 V |
| cldo1/cldo3 | 1800 mV | VCC-PM/PLL/DCXO/AVCC, VDD18-DRAM | 1,8 V |
| dldo1 | 1800 mV | VCC-EFUSE | 1,8 V |
| eldo1 | 1075 mV (REG:105) | VCC09-VDD2L (LPDDR5) | 0,9 V (**diverge** do BSP: 1,075 V medido) |
| eldo6 | 800 mV | VDD-CPUS, VDD-USB | 0,8 V |
| demais | ver REG | — | — |

## Pinos e GPIOs usados

| Função | Pinos | Configuração | Fonte |
|---|---|---|---|
| Console UART0 | PB9 (TX), PB10 (RX) | `uart0_pb_pins` (DTSI:350-354) | ESQ p7 (CPUX-TX/CPUX-RX em PB9/PB10). No BSP, `uart0_pins` vem vazio (BSP-DT:4986-4990) e os pinos aparecem UNCLAIMED (PIN:12-13): o U-Boot faz o mux |
| microSD | PF0–PF5 | `mmc0_pins` (DTSI:356-362), 4 bits | PIN:71-76; `bus-width = 4` (BSP-DT:4252) |
| Card detect | PF6 | `GPIO_ACTIVE_LOW \| GPIO_PULL_UP` | BSP-DT:4275 (`cd-gpios = <&pio 5 6 0x11>`); ESQ p7 (SDC0-DET em PF6), ESQ p15 (detecção via Q7). O Andre usa só `GPIO_ACTIVE_LOW` |
| RGMII0 | PH0–PH15 | `gmac0_rgmii_pins` (DTSI:381-390) | PIN:93-108; BSP-DT:5009-5013; ESQ p7 (GMAC1_* nos PH0–PH15) |
| Reset do PHY | PH16, ativo baixo | 10 000 / 150 000 µs | BSP-DT:2977, 2979, 2980 (`<&pio 7 16 1>`); PIN:109 |
| I2C do PMIC | PL0, PL1 (R_I2C0) | `r_i2c0_pins` (DTSI:500-506), 400 kHz | PIN:186-187; BSP-DT:1839 (`0x61a80`), 1845 |
| PMIC | R_I2C0 `0x36` | `x-powers,axp318w` | BSP-DT:1857; U-Boot (Yixun Lan) |
| Endereço MDIO do PHY | 1 | `ethernet-phy@1` | BSP-DT:2982; ESQ p18: straps PHYAD0 com pull-up (R170 montado), PHYAD1/2 com pull-down (R172, R173) |

## Ethernet (GMAC0)

| Propriedade | Valor no DTS | BSP | Fonte / observação |
|---|---|---|---|
| `phy-mode` | `"rgmii-id"` | `"rgmii"` (BSP-DT:2945) | Segue o Jerome. Com o Generic PHY a diferença não tem efeito: o glue `dwmac-sun55i.c` trata todos os `rgmii*` igual, e o genphy não programa atraso |
| `tx-internal-delay-ps` | **1620** | `tx-delay = 12` (BSP-DT:2947) = 12 × 180 = **2160 ps** | Passo de 180 ps no A733 (commit `ea0afb4b2`/`3937246ac`). O Jerome diz que 2,16 ns "breaks under heavy load" e que 1,62 ns funciona bem |
| `rx-internal-delay-ps` | 1800 | `rx-delay = 10` = 1800 ps (BSP-DT:2942) | igual ao BSP e ao Jerome |
| `phy-supply` | `swout1` | `phy3v3-supply` = dc1sw1 (BSP-DT:2943) | — |
| `eee-broken-100tx/1000t` | presentes | EEE desligado no BSP (`0004-bsp/06-ethtool-eee.txt`) | Jerome: o link cai em LPI longo; o driver do fabricante desliga EEE |
| PHY | `ethernet-phy-ieee802.3-c22` | `ethernet-phy-id7b74.4412` (BSP-DT:2981) | Não há driver Maxio no mainline nem na fila (`grep` em `drivers/net/phy`): vale o Generic PHY |
| Clock de 25 MHz do PHY | não descrito | `aw,soc-phy-clk-en`, 25 MHz (BSP-DT:2951, 2955) | O binding da fila não tem clock "phy". ESQ p18: o PHY tem cristal próprio Y5 de 25 MHz, `EPHY-CLK-25M` passa por **R116 NC/0R** e `PHY_CLKOUT125` por **R156 NC/0R**. O Jerome confirma que os dois sinais não chegam ao PHY |
| `snps,fixed-burst`, `axi-config`, `mtl-*` | não descritos | presentes (BSP-DT:2946-2969) | para o M3, um por vez |

### Divergência a registrar (TX delay)

- **No nosso BSP 5.15**, com `tx-delay = 12` (2,16 ns), deu **940/939 Mbit/s** em TCP, 0 erros
  (achado 0004, `[60]`).
- **Jerome** (mainline, A7A): 2,16 ns quebra sob carga, 1,62 ns funciona. A varredura do Rabs9
  (commit `0efd5fcb5`, repassada pelo coordenador e não verificada por mim) diz que só 1620 ps
  tem perda zero.
- Hipótese para o M3: o BSP pode compensar de outro jeito (driver Maxio com fixups,
  `phy_has_fixups: 1` em `0004-bsp/30-mdio-phy.txt`; drive strength diferente, veja abaixo).
  Adotei **1620 ps** porque foi testado no mainline nesta placa. Se o lab vir erros, 2160 ps é o
  primeiro experimento.

### Straps do PHY (ESQ p18, recorte em `0005-dts/31-esquema-p18-straps-phy.png`)

| Strap | Montado | Leitura |
|---|---|---|
| RXD0/RXDLY | R175 4,7 k para VCCIO_PHY (R174 NC) | **PHY adiciona ~2 ns no RXC** |
| RXD1/TXDLY | R176 4,7 k para GND (R177 NC) | PHY **não** atrasa o TXC |
| RXD2/PLLOFF | R180 para VCCIO_PHY | PLL desligado em ALDPS |
| CFG_EXT/LDO1/LDO0 | 1 / 0 / 0 | IO do PHY em 3,3 V externo (tabela do próprio esquema) |

Leio "NC/4.7K" como "não montado" e "4.7K 1%" como "montado", que é a convenção do resto do esquema.
**Não conferi na placa.** Se a leitura estiver certa, o RX recebe 2 ns do PHY (por strap) mais 1,8 ns
do MAC. Fica como pergunta para o M3, não mexi.

## dtbs_check e compilação

Comandos (29/11/2026, 21:42–21:44 UTC, worktree de `work/linux` @ `0dd2a4788` + os 2 patches,
`aarch64-none-elf-`, dtschema 2026.9):

```
make ARCH=arm64 CROSS_COMPILE=aarch64-none-elf- O=<build> W=1 allwinner/sun60i-a733-cubie-a7a.dtb
make ARCH=arm64 CROSS_COMPILE=aarch64-none-elf- O=<build> CHECK_DTBS=y allwinner/sun60i-a733-cubie-a7a.dtb
```

- Compila. Com `W=1`, o único aviso do dtc vem do dtsi (`/soc: unit_address_vs_reg`, DTSI:297), e
  nenhum vem do `.dts` (`0005-dts/10-make-dtb-W1.log`). DTB: 23 127 bytes, sha256 `9073cde0…8b094`.
- `dtbs_check`: **65** avisos (`0005-dts/20-...`). A linha de base é um DTS "stub" que só inclui o
  dtsi, com os mesmos `model`/`compatible`: **64** avisos (`21-...`). Para comparar, a Orange Pi 4
  Pro dá 75 (`22-...`).
- **Aviso novo, só 1** (`23-avisos-novos.txt`): `pmic@36: 'interrupts' is a required property`.
  O dtsi da fila não tem o nó do controlador NMI. O driver já o suporta
  (`irq-sunxi-nmi.c`, `allwinner,sun55i-a523-nmi`) e o binding tem `allwinner,sun60i-a733-nmi`
  (commit `3b2a41392`). A correção é no dtsi, em outra issue. No BSP, o pai é
  `intc-nmi@7010320` (BSP-DT:9634-9643), IRQ 0.
- `dt_binding_check DT_SCHEMA_FILES=arm/sunxi.yaml`: sem erros.
- `checkpatch.pl --strict`: só os esperados, ou seja, `Missing Signed-off-by` (política: o humano
  assina) e, no 0002, "does MAINTAINERS need updating?" (o arquivo cai no glob do ARM/Allwinner).

## Trabalho upstream existente

- **Andre Przywara**, "[PATCH 0/2] arm64: dts: allwinner: add Radxa Cubie A7A board", 26/11/2026:
  <https://lore.kernel.org/r/20261126172253.1097838-1-andre.przywara@arm.com>. Tem UART, PMIC
  axp318w em r_i2c0 com **todos** os trilhos e restrições de tensão, `cpu-supply`, SD, LEDs, EEPROM
  e RTC hym8563 em r_i2c1. Não tem Ethernet nem USB. Usa `&hosc` a 26 MHz e `nmi_intc`, que não
  existem no dtsi da nossa fila.
- A placa também entrou na série v6 de **Enzo Adriano** (A733 + Cubie A7S), sobre sunxi/for-next:
  <https://lore.kernel.org/r/20261126-a733-cubie-a7s-dt-v6-0@gmail.com>. Os labels do dtsi dele
  (`r_i2c0_pl_pins`, `nmi_intc`, `hosc`) são diferentes dos do dtsi do Alastair na nossa fila
  (`r_i2c0_pins`, sem NMI, `osc24M`).
- **Jerome Brunet**, net-next v3 do GMAC210 (a fila tem: `ce1c17f71`..`3937246ac`): testado na A7A.
  O exemplo de DT dele: <https://github.com/jbrun3t/linux/commit/aa6f3a5ce4cd6e09ff9be1828915bfe8e87c57df>.
- Driver do PHY Maxio: em revisão, fora da fila e do mainline. Por enquanto, Generic PHY.

**Recomendação:** não enviar este DTS upstream. Ele serve para o nosso boot de bring-up. Quando a
base tiver o dtsi do Enzo, rebasear sobre o DTS do Andre e contribuir só o nó do GMAC0 + `Tested-by`.
Quem decide é o humano.

## Lacunas

1. **PMIC sem interrupção** (sem nó NMI no dtsi): a tecla de energia e os eventos do PMIC não funcionam.
2. **Sem nó `memory`**: depende do fixup de memória do U-Boot (`arch_fixup_fdt`, padrão no booti).
   O BSP mostra 8 GiB em `memory@40000000` (BSP-DT:167-170), mas é DT ao vivo, não dá para saber se
   veio do DTB ou do fixup. Se o boot falhar cedo sem memória, este é o suspeito.
3. **OPPs sem `cpu-supply`** no dtsi (DTSI:119-270): o `cpufreq-dt` cria o dispositivo para
   `sun60i-a733`, que não está na blocklist. Só que o clock `allwinner,sun60iw2-cpupll` não tem
   driver na fila, então o cpufreq fica adiado e não há DVFS. Se aparecer um driver de cpupll sem
   `cpu-supply`, a CPU pode subir a 2,0 GHz com 0,8 V. Adicionar `cpu-supply` é gate humano.
4. **Oscilador:** o dtsi fixa `osc24M` em 24 MHz, mas a placa usa **26 MHz** (CLK:87-88 `dcxo26M`;
   BSP-DT:159-162; ESQ p8 "DCXO-SYS 26MHz_16PF_10PPM"; Andre `&hosc` 26 MHz). O DTS sobrescreve
   para 26 MHz. Sem isso, a árvore de clocks (`pll-ref` = hosc·N/M) seria calculada ~7,7% abaixo,
   com risco de baud errado no console.
5. **Drive strength do RGMII:** o dtsi usa `drive-strength = <40>` + `bias-pull-up` (DTSI:381-390).
   O BSP usa `allwinner,drive = <1>` sem pull (BSP-DT:5009-5013). É candidato a experimento no M3.
6. A Orange Pi 4 Pro da fila não está no `Makefile`, então hoje o `scripts/build.sh` não gera DTB
   sun60i ("AVISO: nenhum DTB sun60i gerado"). Com o 0002, passa a gerar o da A7A.

## Perguntas para o humano

1. **Reguladores:** aprova a política "sem restrição de tensão, só dcdc1/swout1/swout2,
   always-on" para o primeiro boot? Ou prefere as restrições do Andre (min = max = 3,3 V no dcdc1)?
   As restrições só escrevem se a leitura do registrador divergir de 3,3 V.
2. **swout1 `always-on`**: no BSP o `dc1sw1` não é always-on, só está ligado porque a Ethernet o
   usa. Mantenho always-on no bring-up?
3. **TX delay:** confirma 1620 ps (Jerome, mainline) em vez de 2160 ps (BSP, 940 Mbit/s no 5.15)?
4. **Inspeção visual (opcional):** confirmar na placa que R116 e R156 (perto do PHY, ESQ p18) não
   estão montados, e que R175 e R176 estão. Isso fecha a questão do clock e dos straps de atraso.
5. **Estratégia upstream:** seguir com DTS próprio só para bring-up e convergir para o do Andre?
6. **Copyright:** o `.dts` só tem SPDX. Quer uma linha de copyright em seu nome antes de assinar?
