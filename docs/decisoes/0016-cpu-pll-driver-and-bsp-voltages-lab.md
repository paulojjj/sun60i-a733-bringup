# 0016 — CPU PLL driver port and this board's BSP CPU voltages (LAB-only)

- **Date:** 2026-12-07
- **Decided by:** the human, in the chat on 2026-12-07. They asked "Corrija a CPU, por favor"
  ("fix the CPU, please"). Then, to a two-question prompt, they answered:
  - "Driver + BSP voltages (Recommended)": port the BSP CPU PLL driver and use this board's BSP
    voltage table;
  - "Allow read-only devmem": read-only register reads on the board for the port.
- **Context:** finding 0016 / #89. The mainline kernel has no cpufreq on the A733. Both clusters
  stay at the boot loader's 1014 MHz / 0.80 V. md5 of 1 GiB runs 1.4-1.6x slower than on the BSP
  kernel. CLAUDE.md gates both a BSP driver port and voltage/regulator changes in the device tree.

## Decision

The release kernel carries, as LAB-only (`profiles/release`, listed in DOC-02):

| Change | Source |
|---|---|
| `ccu-sun60i-a733-cpupll.c` (patch 0035), `CONFIG_SUN60I_A733_CPUPLL` | BSP `ccu-sun60iw2-cpupll.c` (radxa/allwinner-bsp cubie-aiot-v1.4.8) |
| OPP tables (patch 0036), A55 416-1794 MHz at 0.80-1.00 V, A76 416-2002 MHz at 0.80-1.05 V | this board's eFuse bin of the BSP table, read from BSP 5.15 debugfs on this board |
| CPU cooling, power_allocator thermal (patch 0036, release.config) | BSP DT values (sustainable-power, dynamic-power-coefficient, trips) |

No voltage above the BSP's value for this board's bin is used.

## Consequences

- LAB-only: not proposed upstream as it is. The upstream path needs a DT binding, speed bins from
  the eFuse via nvmem instead of one board's table, and review. Sending is a human gate.
- Another board with a different speed bin may need different voltages. The release notes must
  say the table fits this board.
