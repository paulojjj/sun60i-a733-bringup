# 0003 — Base do kernel: sunxi/for-next fixado + séries upstream (base B)

Data: 29/11/2026 · Proposta por: Claude (kernel-dev), issue #16 · Substitui a 0002 ·
**Aprovação humana: pendente (merge do PR)**

## Contexto

A 0002 escolheu v7.2.7 + a fila do Armbian PR #10712. A fila está parada desde 07/10/2026, e o
upstream andou mais rápido que ela. O relatório do pesquisador (29/11/2026) mostrou:

- o **DTS da Cubie A7A** já existe upstream, do Andre Przywara (26/11), e entrou na série v6 do
  Enzo Adriano, que traz o `sun60i-a733.dtsi` comum a A7A, A7S e A7Z;
- o **GMAC210** (Ethernet) do Jerome Brunet foi validado por ele **na A7A** (net-next v3);
- o **AXP318W** chegou à v9, com revisões do Chen-Yu Tsai e do Mark Brown;
- as correções de pinctrl e de clock do A733 já estão em revisão, várias com `Tested-by` em A7S,
  A7Z e Orange Pi 4 Pro;
- PCIe e USB (Alastair D'Silva) também estão em revisão.

Em 29/11/2026 o humano escolheu a **opção B**: trocar a fila do Armbian pelo `sunxi/for-next`
fixado num commit, mais as séries upstream aplicadas com `b4 shazam`. Com isso o objetivo do projeto
passa a ser **validar a A7A e contribuir com testes** (`Tested-by`, dados do lab), mantendo em
`patches/` só o que for nosso.

## Decisão

**Base:** `https://git.kernel.org/pub/scm/linux/kernel/git/sunxi/linux.git`, commit
`abcb290978fbfddb56fc77171918dd8b8ef3e81b` ("Merge branch 'sunxi/dt-for-7.5' into
sunxi/for-next", v7.4-rc1 + sunxi). É a base declarada pela v6 do Enzo. O `build.sh` agora aceita
SHA em `BASE_REF` (busca com `fetch --depth 1 <sha>`).

**Séries** (`series.txt`, nesta ordem, cada uma com `b4 shazam --add-link`):

| # | Série | Versão / data | Message-id | Patches |
|---|---|---|---|---|
| 1 | pinctrl: sunxi: a733: do not switch the mux to read IRQ lines (Vinicius Pedrosa) | 10/11/2026 | `20261110130157.112155-1-vinicius.eduardo.pedrosa@gmail.com` | 1 |
| 2 | pinctrl: sunxi: use automatic voltage detection on A733 (Enzo Adriano) | v4, 26/11/2026 | `20261125-a733-pinctrl-v4@gmail.com` | 1 |
| 3 | clk: sunxi-ng: a733: Keep SCP firmware bus clocks enabled (Enzo Adriano) | v2, 12/11/2026 | `20261112-a733-fwclk-v2@gmail.com` | 1 |
| 4 | clk: sunxi-ng: a733: Mark msi-lite0 clocks as critical (Alastair D'Silva) | 26/11/2026 | `20261126071251.2671198-1-alastair@d-silva.org` | 1 |
| 5 | regulator: Add X-Powers AXP318W PMIC support (Jerome Brunet) | v9, 27/11/2026 | `20261127-axp318-regulator-v9-0-986b68f3c4a0@baylibre.com` | 1-4 (`-P 1-4`) |
| 6 | serial: 8250_dw: Allwinner A733 UART support (Vinicius Pedrosa) | v2, 19/10/2026 | `cover.1792439398.git.vinicius.eduardo.pedrosa@gmail.com` | 4 |
| 7 | net: stmmac: Add support for Allwinner A733 GMAC210 (Jerome Brunet) | net-next v3, 23/09/2026 | `20260923-allwinner-a733-gmac-support-v3-0-15735155a789@baylibre.com` | 2-5 (`-P 2-5`) |
| 8 | pinctrl: sunxi: number the IRQ banks from the first one that has IRQs (Pablo Mazzini) | v3 RESEND, 24/11/2026 | `20261124215048.42074-1-pmazzini@gmail.com` | 2-3 (`-P 2-3`) |
| 9 | arm64: dts: allwinner: add A733 and Radxa Cubie A7 support (Enzo Adriano; A7A do Andre Przywara) | v6, 26/11/2026 | `20261126-a733-cubie-a7s-dt-v6-0@gmail.com` | 5 |

Os patches 1/3 do item 8, 5/5 do item 5 e 1/5 do item 7 **não aplicam como foram postados**: só uma
linha de contexto difere (detalhes no achado 0006). Eles vão rebaseados em `patches/`, com as linhas
adicionadas e removidas idênticas às do original e uma nota `[a733-bringup: ...]`.

**Patches nossos** (`patches/`, aplicados depois das séries):

| Arquivo | O que é |
|---|---|
| `0001-pinctrl-sunxi-dt-number-the-IRQ-banks-from-the-first.patch` | Mazzini v3 1/3, rebaseado (autor original) |
| `0002-regulator-axp20x-add-support-for-the-AXP318W.patch` | AXP318W v9 5/5, rebaseado (autor original) |
| `0003-dt-bindings-net-sun8i-emac-Add-A733-GMAC210-compatib.patch` | GMAC210 v3 1/5, rebaseado (autor original) |
| `0004-arm64-dts-allwinner-a733-add-GMAC0-Ethernet-controll.patch` | **nosso**: nó `gmac0` + `rgmii0_pins` no `sun60i-a733.dtsi` |
| `0005-arm64-dts-allwinner-cubie-a7a-enable-GMAC0-Ethernet.patch` | **nosso**: GMAC0 + PHY na A7A (valores do Jerome) |

`VENDOR_DIRS` fica vazio. `vendor/armbian-pr10712` continua no repositório como referência.

**Config:** a mesma `config/00-base-armbian-edge-7.2.config.ref` com `olddefconfig`. No fragmento
`config/a733-bringup.config`, sai `PCIE_SUN55I_RC` (não existe nesta base) e entra
`EEPROM_AT24=y` (motivo no achado 0006, "Riscos").

## Consequências

- Ficamos alinhados com o que vai entrar no mainline. O que o lab medir vira `Tested-by` direto nas
  séries em revisão: GMAC210, AXP318W, pinctrl, DT v6/v7.
- **Reguladores:** o DTS da A7A agora é o do Andre, com **todos** os trilhos do AXP318W e restrições
  de tensão. O núcleo de reguladores **escreve** no PMIC quando a tensão atual está fora da faixa
  (`apply_uV`) e desliga os trilhos sem `always-on` e sem consumidor 30 s depois do boot. A tabela e
  as divergências em relação ao BSP estão no achado 0006. **O primeiro boot depende da revisão humana
  dessa tabela**, sobretudo do `eldo1` (LPDDR5 VDD2L): o DTS fixa 0,9 V, e o BSP roda a 1,075 V.
- O kernel sobe de 7.2 para 7.4-rc1 (base de desenvolvimento, não estável). Isso é aceitável para
  bring-up, e o kernel seguro do lab continua sendo o BSP.
- As séries mudam de versão com frequência. Cada atualização é um PR que troca o message-id em
  `series.txt` e refaz o build. Quando uma série for aceita no `sunxi/for-next`, ela sai de
  `series.txt` e o SHA da base avança.
- Os três patches rebaseados em `patches/0001-0003` são temporários: saem quando os autores
  rebasearem.
- O PR #15 (DTS próprio sobre a fila antiga) fica como referência. As fontes que ele levantou
  (esquema, straps do PHY, delays) foram reaproveitadas no patch 0005.

## O que fica de fora e quando entra

| Item | Message-id | Quando |
|---|---|---|
| PCIe (Alastair D'Silva) | `20261125062948.1234677-1-alastair@d-silva.org` | M5, quando houver adaptador NVMe |
| USB (Alastair D'Silva) | `20261127073231.1776847-1-alastair@d-silva.org`, `20261127100808.2292229-1-alastair@d-silva.org` | depois do M2, se o lab precisar de USB (o Wi-Fi da A7A é USB) |
| Driver do PHY Maxio MAE0621A v3 (Andre Przywara) | `20260926225625.25969-1-andre.przywara@arm.com` | M3, se o Generic PHY não bastar (EEE, LEDs, atrasos do PHY) |
| v7 do Enzo (A7A com `vcc-pk-supply = bldo1`, `clock-osc32k`, pinos PC0/PC1 no mmc2) | — | quando for postada: troca direta em `series.txt` |
| Reenvio do GMAC210 (Jerome) e o nó DT oficial dele | — | quando sair: trocar o item 7 e, se o nó dele vier, descartar os nossos 0004/0005 |
| Nó de watchdog, `reserved-memory` do BL31, OPPs/cpufreq | — | ainda não existem upstream; ver riscos no achado 0006 |

## Proposta de revisão das metas do SPEC (texto sugerido; editar o SPEC é gate humano)

Sugestão para a seção 1 ("Dentro"):

> **Dentro:** kernel `sunxi/for-next` fixado num commit (decisão 0003) + séries do A733 em revisão,
> aplicadas com `b4`, + nossos patches; validação da Cubie A7A com dados do lab; Ethernet gigabit
> (P1); PCIe/NVMe (P2, depende das séries do Alastair e de adaptador); estabilidade básica (boot,
> microSD, USB, temperatura, reboot); `Tested-by:`, relatórios e, quando faltar algo upstream,
> patches próprios.

Sugestão para a seção 2 (metas), mantendo os números atuais e acrescentando:

| Área | Critério | Como medir |
|---|---|---|
| Upstream | `Tested-by` da A7A enviado (pelo humano) para GMAC210, AXP318W e DT do A733 | link do lore |
| Base | rebase para cada nova versão das séries em até 1 semana, com build verde | PR + `manifest.json` |

E na linha "Upstream" atual: trocar "patch enviado e respondido por mantenedor" por "`Tested-by` ou
patch enviado e respondido por mantenedor".

Sugestão para a seção 6 (marcos):

- **M3 Ethernet**: passa de "BSP × mainline, patch" para "validar o GMAC210 do Jerome na A7A
  (delays 1620/1800 ps, EEE) e reportar".
- **M4 Comunidade**: `Tested-by` nas séries + o nó GMAC0 da A7A (patches 0004/0005), se o Jerome
  não enviar o dele.
- **M5 PCIe/NVMe**: "testar as séries do Alastair"; portar do BSP só se elas não servirem.

Sugestão para a seção 9: marcar "Base do kernel" como decidida pela 0003 (depois do merge).
