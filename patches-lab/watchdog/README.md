# A733 watchdog (issue #22, finding 0009)

- `watchdog-a733.dts-frag`: the node tested on the board (entry `teste-wdt` = VBUS DTB + this node).
- `0001-dt-bindings-watchdog-sunxi-Add-Allwinner-A733-compat.patch` and
  `0002-arm64-dts-allwinner-sun60i-a733-Add-watchdog-node.patch`: in upstream format (English),
  on top of base B without LAB (`3afd879a8`). Worktree `../wt/wdt`, branch `t22/wdt`. They do not depend on
  Alastair's USB series.
  - `checkpatch --strict`: only the expected `Assisted-by` warning and error.
  - `Signed-off-by` of the human (authorized by them for all upstream patches, 2026-11-30).
  - `dt_binding_check` of the YAML: ok. `dtbs_check` for the Cubie A7A: 0 warnings before and 0 after
    (the 1st version had the interrupt with 3 cells; the A733 GIC uses 4. Fixed and retested).
- Sources: BSP radxa/allwinner-bsp @ cubie-aiot-v1.4.6 (`configs/linux-6.1/sun60iw2p1.dtsi`,
  `drivers/watchdog/sunxi_wdt.c`: `wdt_v103_reg` == mainline's `sun55i_wdt_reg`).
- Sending to the lists = human gate.
