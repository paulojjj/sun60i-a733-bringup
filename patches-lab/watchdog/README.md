# Watchdog do A733 (issue #22, achado 0009)

- `watchdog-a733.dts-frag`: o nó testado na placa (entrada `teste-wdt` = DTB do VBUS + este nó).
- `0001-dt-bindings-watchdog-sunxi-Add-Allwinner-A733-compat.patch` e
  `0002-arm64-dts-allwinner-sun60i-a733-Add-watchdog-node.patch`: em formato upstream (inglês),
  sobre a base B sem LAB (`3afd879a8`). Worktree `../wt/wdt`, branch `t22/wdt`. Não dependem das
  séries USB do Alastair.
  - `checkpatch --strict`: só o aviso e o erro esperados do `Assisted-by`.
  - `Signed-off-by` do humano (autorizado por ele para todos os patches upstream, 30/11/2026).
  - `dt_binding_check` do YAML: ok. `dtbs_check` da Cubie A7A: 0 avisos antes e 0 depois
    (a 1ª versão tinha a interrupção com 3 células; o GIC do A733 usa 4. Corrigido e retestado).
- Fontes: BSP radxa/allwinner-bsp @ cubie-aiot-v1.4.6 (`configs/linux-6.1/sun60iw2p1.dtsi`,
  `drivers/watchdog/sunxi_wdt.c`: `wdt_v103_reg` == `sun55i_wdt_reg` do mainline).
- Envio para as listas = gate humano.
