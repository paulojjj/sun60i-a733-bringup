# A733 thermal sensor (THS) (issue #25, decision 0010, finding 0010)

- Base: base B + watchdog (`../wt/wdt`, `03fad136a`) + the A523 THS series v6 from Mikhail Kalashnikov
  (`b4 am 20260913145527.18148-2-iuncuim@gmail.com`, 5 patches, applied cleanly with `git am -3`).
  Worktree `../wt/ths`, branch `t25/ths`.
- On top of it, in upstream format (English):
  - `0001` dt-bindings: nvmem: sunxi-sid: A733 compatible (A64 fallback);
  - `0002` dt-bindings: thermal: sun8i: A733 THS;
  - `0003` thermal/drivers/sun8i: A733 support (5 sensors, BSP constants, eFuse layout at 0x44);
  - `0004` arm64: dts: sun60i-a733: SID + THS nodes + 5 thermal zones (critical trips only).
- `checkpatch --strict`: only the expected `Assisted-by` warning and error. `dt_binding_check` and
  `dtbs_check`: 0 warnings (`dtbs_check.txt`).
- `Signed-off-by` of the human (decision 0009). Sending to the lists = human gate; the series depends on
  the A523 v6 series being merged first.
- Tested kernel: `../wt/out-ths` (Image built from the tree above before the commits were split, same diff;
  modules from `out-b`, same config, no MODVERSIONS).
- Review of PR #28 (manager, approved with conditions): the 0003/0004 messages were revised (the sensor mapping
  rests on the BSP driver defines with the load test as support, the init/period/interrupt differences versus
  the BSP, the 0x400 register size), and a blank line was added before `thermal-zones`. Now `t25/ths` @
  `c331cbf0f`. The tested tree is kept as `keep/ths-tested-a06ab47b9`; the code is the same and the DTB is
  identical (compared with `dtc`).
