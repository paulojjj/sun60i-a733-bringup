# 0004 — M1: Ethernet baseline on the BSP kernel

Date: 2026-11-29, 21:16 UTC. Role **lab**. Issue #5. Branch `t/5-linha-base-bsp`.

- Board: Radxa Cubie A7A, card with the official **rsdk-t8** image (finding 0003), entry `seguro`.
- Kernel: `Linux radxa-cubie-a7a 5.15.147-10-a733 #10 SMP PREEMPT Sat Sep 27 11:03:03 UTC 2025`
  (`AW BSP version: cffd11fb11, 2025-09-27`), with `module_blacklist=aic8800_fdrv,aic_load_fw,aic_btusb`.
- Command: `lab/coleta-bsp.sh`, run as root over SSH (read-only; mounts debugfs if needed).
- Raw data: [`0004-bsp/`](0004-bsp/). File `NN-*.txt`, cited below as `[NN]`.

## Link state

- `ethtool eth0` `[02]`: **1000Mb/s Full**, autonegotiation on, `PHYAD: 1`, `Transceiver: external`,
  pause `Symmetric Receive-only`. EEE: **off** (the PHY and the partner advertise 100/1000) `[06]`.
- Driver `st_gmac`, version `Jan_2016` `[04]`; modules `CONFIG_AW_GMAC=m`, `CONFIG_DWMAC_SUNXI=m`,
  `CONFIG_STMMAC_ETH=m` and `CONFIG_MAXIO_PHY=m` `[50]`.
- Counters `[03]`: no non-zero error, drop, underflow or overflow at collection time.
  There were 109 TX and 84 RX frames, i.e. SSH traffic only: collection was ~2 min after boot.
- MAC registers: `ethtool -d eth0` `[05]`.

## Controller and PHY

- GMAC0 at `0x04500000` (+ `0x04508000`, size `0x1000`), `compatible = "allwinner,sunxi-gmac-210", "snps,dwmac-5.20"` `[20]`.
  dmesg `[51]`: `User ID: 0x20, Synopsys ID: 0x53`, `DWMAC4/5`, `Using 32 bits DMA width`,
  `Phy use soc fanout`, `RGMII use internal transmit clock`, `Not found delay-maps in dts`.
- GMAC1 at `0x04510000`: `status = "disabled"` (no second port on the A7A).
- PHY: **Maxio MAE0621A** (`phy_id: 0x7b744412`, driver `MAE0621A/B-Q3C(I) Gigabit Ethernet`,
  `phy_has_fixups: 1`) at `stmmac-0:01` `[30]`. The DT declares it as `ethernet-phy-id7b74.4412`, address 1.

## Properties of the `ethernet@4500000` node (BSP DT, `[20]`/`[21]`)

| Property | Value | Reading |
|---|---|---|
| `phy-mode` | `"rgmii"` | delays are **not** in the PHY |
| `tx-delay` | `0x0c` (12) | TX delay in the MAC, BSP driver unit |
| `rx-delay` | `0x0a` (10) | RX delay in the MAC |
| `aw,soc-phy-clk-en` | (empty) | the SoC supplies the PHY reference clock |
| `clock-names` | `stmmaceth pclk phy ptp_ref` | |
| `assigned-clocks` / `-rates` | clock `phy` → **25 000 000 Hz** | |
| `resets` | `stmmaceth`, `ahb` | |
| `interrupt-names` | `macirq eth_lpi tx0_irq rx0_irq` (SPI 172, 178, 173, 174) | |
| `phy3v3-supply` | `axp8191-dc1sw1` (3.3 V; child of `dcdc1`) | `[45]` |
| `dwmac3v3-supply` | `axp8191-dc1sw2` (3.3 V, `always-on`) | `[45]` |
| PHY `reset-gpios` | **PH16**, active low | `<&pio 7 16 1>` |
| PHY `reset-assert-us` / `-deassert-us` | **10 000 µs** / **150 000 µs** | |
| PHY `max-speed` | 1000 | |
| `snps,fixed-burst`, `snps,en-tx-lpi-clockgating`, `snps,axi-config`, `snps,mtl-{rx,tx}-config` | present | details in the `.dts` `[21]` |

- Pins `[44]`: **PH0–PH15**, function `rgmii0`, all owned by `4500000.ethernet`.
- Clocks `[10]` (`clk_summary` tree):
  - `gmac0-phy` at **25 MHz**, enabled, below `pll-peri0-150m`
    (`dcxo26M > dcxo > pll-ref > pll-peri0 > pll-peri0-2x > pll-peri0-600m > pll-peri0-300m > pll-peri0-150m`);
  - `gmac0` and `gmac0-mclk` at 26 MHz, children of `dcxo`, enabled;
  - `gmac-ptp` at 24 MHz, child of `sys24M`;
  - `pll-peri0-25m` exists (25 MHz), but with `enable_count 0`.

## Relation to the leads in finding 0001

- **RGMII delays:** confirmed that the BSP uses `phy-mode = "rgmii"` with the delay in the MAC (`tx-delay = 12`,
  `rx-delay = 10`). The forum report about the "factory value 12" on TX matches what is in this DT.
  Even so, on this BSP the link comes up at 1 Gbps with no errors in the counters. Throughput is still to be measured: `iperf3`
  from the board to the VM is blocked on the network (finding 0003, Step 3).
- **PHY clock:** the SoC generates the PHY's 25 MHz (`aw,soc-phy-clk-en`, "Phy use soc fanout"). If the
  mainline DT does not do this, the PHY has no clock.
- **PHY reset:** PH16, with the BSP's 10 ms / 150 ms timings. This is the source for hypothesis 3 of 0001.
- **Power:** AXP8191 `dc1sw1` and `dc1sw2` at 3.3 V. Touching this in the DT is a human gate.

## Throughput on the BSP (`[60]`, 2026-11-29 21:23 UTC)

The human put the board on the same subnet as the VM. After `nmcli con down/up` over the serial console, DHCP gave
**10.1.50.113** to the board (previously 10.1.91.114; `BOARD_HOST` in `lab.conf` updated). The server was the
VM's `iperf3 3.20` (10.1.50.102) and the client was the board's `iperf3 3.9`. Same switch, ping of 0.44 ms.

| Test | Result |
|---|---|
| TCP board → VM (board TX), 30 s | **940 Mbit/s**, 0 retransmissions |
| TCP VM → board (RX, `-R`), 30 s | **939 Mbit/s**, 19 retransmissions |
| UDP board → VM, `-b 900M`, 10 s | 900 Mbit/s, loss 92/776 869 (0.012%) |
| UDP VM → board, `-b 900M -R`, 10 s | 867 Mbit/s, loss 28 886/777 010 (**3.7%**) |
| `ethtool -S eth0` after the tests | no error, drop, underflow or overflow ≠ 0 |

- TCP sits at the practical gigabit limit in both directions. **This is the reference target for M3
  on mainline.**
- 3.7% loss on UDP receive, with the MAC counters at zero: probably the board's stack or CPU
  cannot keep up at 900 Mbit/s with a single flow, rather than a link problem. Not investigated.
- The network issue from finding 0003 (the board's `iperf3` to the VM did not transfer) **went away** with
  both on the same subnet.

## Pending items

- Reading the PHY registers over MDIO: left for M3, if needed.

## Appendix: PCIe on the BSP (2026-11-29 ~21:30 UTC, `lab/coleta-bsp-pcie.sh`, data in [`0004-bsp/pcie/`](0004-bsp/pcie/))

- **No PCIe device.** `lspci` shows only the root bridge `00:00.0 PCI bridge [0604]: Device [1f6d:abcd]`
  and nothing on bus 01. There is no `/dev/nvme*`; `nvme.ko` exists (`CONFIG_BLK_DEV_NVME=m`), but did not load.
  On the root bridge: `LnkCap 8GT/s x1` and `LnkSta 2.5GT/s (downgraded)`. dmesg shows
  `sunxi:pcie-rc-6000000.pcie:[ERR]: Speed change timeout` / `PCIe speed of Gen1`, and U-Boot already showed
  `Link up timeout`. This fits an empty slot, but it cannot be told apart from a link that fails to train.
- BSP DT node (`21-dt-completo.dts`, `pcie@6000000`): `compatible = "allwinner,sunxi-pcie-v300-rc"`,
  `num-lanes = 1`, `max-link-speed = 3`, `phys = <&combo1-pcie-phy>` (combophy `6c00000.serdes`),
  `reset-gpios` **PE13**, `power-gpios` **PE11**, `wake-gpios` **PE12** (flags 0),
  `pcie3v3-supply` = AXP8191 `dcdc1` (3.3 V), `pcie1v8-supply` = `bldo1` (1.8 V). The combophy uses `serdes1v8`.
- Clocks (`30-clk-pcie.txt`): `pcie0-aux` 24 MHz, `pcie0-axi-slv` 400 MHz, `dcxo-serdes0/1` 200 MHz,
  `serdes-phy-cfg` 100 MHz, `its-pcie0-aclk` 26 MHz.
- **Human's decision (2026-11-29):** there is no M.2/NVMe adapter, so **the PCIe/NVMe test is left for the
  future**. This no-device baseline stays as the reference.
