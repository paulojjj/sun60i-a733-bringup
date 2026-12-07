# 0012 — Ethernet validation on mainline: 20/20 boots, iperf3 60 s, 24 h soak (issue #20)

Date: 2026-12-01. Kernel: `75a2ef347` on `t29/consolidated` (worktree `../wt/f4`, artefacts
`../wt/out-f4`, `7.4.0-rc1-a733bringup+` build #2), the Phase 4 kernel (finding 0011). The GMAC0
node has `phy-mode = "rgmii"`, `tx-internal-delay-ps = <2160>` and `rx-internal-delay-ps = <1800>`.
The board is the Cubie A7A with 8 GB of RAM, and the link partner is the lab switch. The iperf3
server is the lab VM (`10.1.50.102`, iperf 3.20). The board runs iperf 3.9.

## Summary

| criterion (issue #20) | result | evidence |
|---|---|---|
| 20/20 automatic boots, each with `uname -r` and link 1000/Full (M2) | **20/20** twice (`75a2ef347`, then `694cb6900` with the log fixes); 0 BOOT0 retries | `boots20/`, `boots20-fixed/` |
| no GMAC/PHY errors and `dmesg_errors_unknown 0` (decision 0011; was `dmesg_errors 0`) | **met** on `694cb6900` (`boots20-fixed/`). First run: 7–14 per boot, all from USB/Wi-Fi/combo PHY, **0 from the GMAC** (see below) | `boots20/teste-boot-bNN.txt`, `teste-link-bNN.txt` |
| iperf3 60 s per direction, TX ≥ 900 and RX ≥ 900 Mbit/s | **TX 938 / RX 938**, ping loss 0 %, interface errors 0 | `boots20/teste-eth.txt` |
| 24 h bidirectional load with 2160 ps: 0 errors, 0 link drops, clean dmesg | **failing on the tested kernels**: the board froze under load (4 h 41 min, 540 s, <60 s). Root cause found: MAC interrupt storm on RBU from mainline commit 1b9707e6f1a9; fix `patches/0007` (MAC IRQ services the DMA status) passes 600 s bidir (see "Root cause"). 24 h run with the fix still to do | `logs/20261201-112921-semtx-eth-soak` |
| temperature logged during the 24 h | 62–67 °C over the 40 min | same |

## 20-boot campaign

Command (lab VM, repo `e021ed7`):

```
PER_BOOT="boot link" IPERF_SECONDS=60 lab/run.sh --boots 20 ../wt/out-f4 boot eth
```

Log: `logs/20261201-111059-4c9c966a5c8a` (2026-12-01 11:10–11:25). Each boot is a full power cycle
through the Tuya plug, then menu entry 2 (`teste`) on the serial line. `PER_BOOT` runs `boot.sh`
and `link.sh` after every boot (files `teste-boot-bNN.txt` and `teste-link-bNN.txt`).

- `resultado.json`: `boots.ok = 20/20`, `returned_to_safe = true`, `pass = true`, no failing check.
- Every boot reported `link_1000_full PASS` and `eth_dmesg_clean PASS`, with the link up before the
  test started (`link_up_s 0`).
- `serial-excerpt.txt`: 21 BOOT0 banners (20 test boots and the return to the safe kernel) and no
  "BOOT0 não apareceu" retry line.

### dmesg errors

`boot.sh` counts every `err`/`crit`/`alert`/`emerg` line. The count per boot was 14, 14, 11, 14, 14,
then 7 or 8. All lines fall into five groups, and none comes from the GMAC:

| message | source |
|---|---|
| `usb 1-1.2: device descriptor read/64, error -32`, `not accepting address`, `usb 1-1-port2: unable to enumerate` / `Cannot enable` | the USB 3 SSD on hub port 2 (J4), which does not work in that port (finding 0009). Only on boots 1–5. |
| `aic_load_fw ... probe ... failed with error -1` | the AIC8800 firmware loader, which detaches after loading the firmware (finding 0008) |
| `usb_err:<aicwf_usb_rx_submit_all_urb,234>: bus is not up=0` | AIC8800 driver during that same handover (1 of 20 boots) |
| `ieee80211 phy0: ... CAUTION: USING PERMISSIVE CUSTOM REGULATORY RULES` | AIC8800 driver banner |
| `[SERDES-COMBOPHY] parse_dt failed ret=-517` | the LAB Armbian combo PHY driver deferring its probe (`-EPROBE_DEFER`), then probing (1 of 20 boots) |

Why the hub port 2 errors stop after boot 5: the full dmesg of boot 20 (`boots20/dmesg.txt`) has
no `1-1.2` line at all. The hub reports ports 3 (Lexar flash drive) and 4 (AIC8800), and the PNY
drive enumerates on the bottom USB-A port (`2-1`). Port 2 never even reports a connect. Finding 0009
(rounds 2–4) found the same SSD (A-DATA SD600Q) failing on that J4 port with both the BSP and the
mainline kernel, and showed the port itself works with a flash drive. Its absence elsewhere was a
bad contact that was fixed by reseating it. So on boots 1–5 the hub saw a connect and enumeration
failed (-32/-71), and from boot 6 on it saw nothing. Both are the same SSD/cable contact fault, not
a kernel change: all 20 boots ran the same kernel and DTB. Nobody touched the board during the
campaign. The human can confirm this, but it was not checked physically.

The manager's ruling (issue #20, 2026-12-01) accepts the AIC8800, combo PHY and hub port 2 groups
as unrelated to Ethernet (the combo PHY deferral is to be re-examined at the PCIe/NVMe milestone).
It recommends the criterion "no GMAC/PHY errors and no unexplained errors". Changing the criterion
text is a human gate. `lab/testes/boot.sh` now reports `dmesg_errors` (raw) and
`dmesg_errors_unknown`, and fails on unknown > 0. Its allowlist cites a source for each entry and
never covers GMAC/stmmac/dwmac/eth lines.

So the M2 criterion "`dmesg_errors 0`" is not met by the raw count, but the Ethernet part of it is.
The manager decides whether the Ethernet-only reading is acceptable for M2/M3.

## Root causes of the known dmesg errors (2026-12-01, code reading)

Investigated at the human's request, from the boot 20 dmesg (`boots20/dmesg.txt`) and the sources
that were actually built: the AIC8800 driver in `../wt/aic-f4/USB/driver_fw/drivers/aic8800/` and
the kernel in `../wt/f4` @ `75a2ef347`. Not yet confirmed on the board.

| dmesg line | root cause | real fault? | possible fix |
|---|---|---|---|
| `aic_load_fw 1-1.4:1.{0,1,2}: probe with driver aic_load_fw failed with error -1` (every boot) | The module enumerates as `a69c:8d80` (firmware-load mode). `aic_load_fw` uploads the firmware (dmesg 5.8–6.4 s), the device disconnects and comes back as `a69c:8d81` (Wi-Fi mode, 7.6 s). With `fw_loaded == 1`, `aicwf_usb_probe()` (`aic_load_fw/aicwf_usb.c:1685`) declines 8D81 on purpose so that `aic8800_fdrv` takes it, but it returns `-1` (`-EPERM`). The driver core only stays quiet for `-ENODEV`/`-ENXIO` (`drivers/base/dd.c:638`); any other value is logged by `dev_err`. | no: `aic8800_fdrv` binds right after (9.1 s) | return `-ENODEV` there (one line in our out-of-tree build) |
| `usb_err:<aicwf_usb_rx_submit_all_urb,234>: bus is not up=0` (boot 12 only) | In `aic_load_fw/aicwf_usb.c:233`, the RX refill work (`aicwf_usb_rx_urb_work`) runs after the bus went to `USB_DOWN_ST` (0) at the post-firmware disconnect. It logs at error level and returns without doing anything. A race at the 8d80 → 8d81 handover. | no | cancel the work before the state change, or drop the message to debug |
| `ieee80211 phy0: ... ** CAUTION: USING PERMISSIVE CUSTOM REGULATORY RULES **` (every boot) | `aic8800_fdrv/rwnx_mod_params.c:1855–1870`: the banner is in the `else` of `if (regulatory_set_wiphy_regd_sync(...))`, so it is printed when the self-managed regdomain was set **successfully**, which is by design (it warns that the driver's own permissive rules are in use), but with `wiphy_err`. (An earlier version of this finding and of the commit message called this an inverted `if/else`, which is wrong.) The regdomain comes from the driver's own table with `CONFIG_COUNTRY_CODE = "00"` (world, `aic8800_fdrv/Makefile:9`). | no fault, but the board runs with the world domain, not the country it is used in | log it at notice level (it is printed on success by design; only the level is wrong). Separately, set the module parameter `country_code` for the country of use (a human choice) |
| `[SERDES-COMBOPHY] parse_dt failed ret=-517` (boot 18 only) | The LAB Armbian driver (`drivers/phy/allwinner/sunxi-cadence-combophy.c:4426`) prints `pr_err` for any `parse_dt` failure, including `-EPROBE_DEFER`. `parse_dt` defers when `serdes1v8-supply = <&reg_cldo5>` (AXP318W PMIC on I2C) is not registered yet, which depends on probe order. The driver core retries the probe later. | no: an ordinary probe deferral, logged at the wrong level | `dev_err_probe()` in the LAB commit. The driver is LAB-only and will be replaced by the upstream USB3 combo PHY mode |
| `usb 1-1.2: ...`, `usb 1-1-port2: ...` (boots 1–5) | the SSD/cable contact on J4 hub port 2 (above and finding 0009) | yes, hardware (contact), not the kernel | reseat or move the SSD (physical, human) |

None of these is an Ethernet fault, and none needs a kernel change for M2 (decision 0011). The four
software ones are logging defects in out-of-tree or LAB code. Fixing them would bring the raw
`dmesg_errors` close to 0, but each fix needs a board run to confirm.

## Log fixes applied and re-validated (2026-12-01)

The human approved fixing the four software logging defects and declined to change the country in
the driver. The country stays a per-installation choice (`country_code` module parameter); it is
not a driver default. The consequence analysis (code reading) showed only log levels change:

- `-1` and `-ENODEV` take the same path in the driver core: the error is negated
  (`drivers/base/dd.c:719`) and the next driver tries (`dd.c:1023–1030`). Only `dev_err` versus
  `dev_dbg` differs (`dd.c:638–645`).
- The bus is only in DOWN in the RX refill work during teardown: the cancelled URBs complete and
  reschedule it. No RX URB is submitted before the bus starts. SLEEP is still logged.
- If the combo PHY deferral never resolves, the kernel still warns at the end of boot with
  `deferred probe pending: <reason>` (`dd.c:314`), and now the reason is recorded.

Changes: `patches-lab/aic8800/0001-quiet-expected-log-errors.patch` (repo `b7e587e`) and the
LAB-only kernel commit `694cb6900` (`dev_err_probe()` in the Armbian combo PHY driver). Artefacts:
`../wt/out-f4b`, which uses the same modules as `out-f4` except the two stripped AIC8800 modules.

Re-run of the 20-boot campaign, `PER_BOOT="boot link" IPERF_SECONDS=60 lab/run.sh --boots 20
../wt/out-f4b boot eth` (`logs/20261201-130403-b7e587edeed9`, copy in `boots20-fixed/`):

- **20/20 boots**, link 1000/Full and `eth_dmesg_clean` on every boot, 0 BOOT0 retries;
- **`dmesg_errors_unknown 0` on all 20 boots** (decision 0011);
- iperf3 60 s **TX 938 / RX 938 Mbit/s**, ping loss 0 %;
- raw `dmesg_errors`: 5,5,5,5,5,5,5,5,0,0,0,1,0,3,5,5,5,7,7,7. Every line is the SSD on hub port 2
  (`Cannot enable` 45, `unable to enumerate` 14, `descriptor read -32` 12, `not accepting address
  -71` 9). No AIC8800 or combo PHY line remains. Boot 20 logs
  `ieee80211 phy0: using permissive self-managed regulatory rules (country "00")` at notice level.

Wi-Fi regression with the patched driver: `ENTRY=2 lab/run-sem-tx.sh wifi-bsp 900` with
`WIFI_SOAK=120` (`logs/20261201-131823-semtx-wifi-bsp`, copy in `wifi-fixed/`). Firmware load, scan
and connection passed, 120 s stable, RX 255 / TX 300 Mbit/s (267/302 in finding 0011), 0 oops.

The only raw errors left come from hardware (the SSD contact). Reseating or moving the SSD is a
physical action for the human.

## Soak test

`lab/testes/eth-soak.sh` runs `iperf3 --bidir` against the VM in chunks of `CHUNK` seconds for
`SOAK_SECONDS`. It checks, from start to end:

- the `/sys/class/net/eth0/statistics` error and drop counters, and every `ethtool -S` counter whose
  name contains err/drop/fail/overflow/underflow/timeout/missed/crc/collision;
- `carrier_changes`;
- new stmmac/dwmac/eth0 error lines in dmesg.

It logs every chunk with the temperatures of the 5 thermal zones (THS, finding 0010). It runs through
`run-sem-tx.sh`, which watches for a hung board (serial silence plus no ping) and returns to the safe
kernel at the end.

Rehearsal: `ENTRY=2 lab/run-sem-tx.sh eth-soak 600` with `SOAK_SECONDS=120 CHUNK=30`
(`logs/20261201-112511-semtx-eth-soak`, copy in `soak-rehearsal/`). It ran 4 chunks with 0 failures,
error counters PASS, link drops PASS and GMAC dmesg clean, with temp_max 61 °C. Bidirectional
throughput was TX 919–921 / RX 933–936 Mbit/s. The exception was the first chunk, at 702/716
Mbit/s, which started 48 s after boot while services were still starting.

24 h run: `SOAK_SECONDS=86400 CHUNK=600`, `ENTRY=2 lab/run-sem-tx.sh eth-soak 90000`, started
2026-12-01 11:29 (`logs/20261201-112921-semtx-eth-soak`).
- Live DT check during the run (2026-12-01 11:45, SSH to the test kernel): `/boot/teste/sun60i-a733-cubie-a7a.dtb`
  has md5 `fab0bda1…`, the same as `../wt/out-f4/dtbs`. Under `/sys/firmware/devicetree/base`,
  `tx-internal-delay-ps` reads `00 00 08 70` (2160) and `rx-internal-delay-ps` reads `00 00 07 08` (1800).
  The script's own header printed 0 for both in this run. `/proc/device-tree` is a symlink that
  `find` does not follow, which is fixed in the repo since then (`find -L /sys/firmware/devicetree/base`).
- Chunk 1 (600 s, uptime 616 s): TX 906 / RX 920 Mbit/s, carrier_changes 1 (the initial link up),
  rx/tx errors 0, 63–64 °C.
- **Stopped at the human's request** on 2026-12-01 12:10, after 4 full chunks (40 min, uptime
  2416 s), by killing the board-side script. `run-sem-tx.sh` then returned the board to the safe
  kernel (`seguro OK`). Partial data is in `0012-eth-validation/soak-24h-paused/chunks.txt`:
  bidirectional TX 906–921 / RX 920–935 Mbit/s, carrier_changes stayed at 1 (the initial link up),
  rx/tx errors 0 and 62–67 °C. There was no oops in the serial log. The final checks (`ethtool -S`
  deltas, GMAC dmesg) did not run, so **the 24 h criterion is still open** and needs a new run.

## Freezes under load and the lockup-detector run (2026-12-03)

Two soak runs froze the board with no oops on the serial (evidence committed in `18389c8`):
`freeze-1-wifi-on/` (f4b kernel, after ~4 h 41 min) and `freeze-2-wifi-off/` (same kernel with
`module_blacklist=aic8800_fdrv,aic_load_fw`, after ~540 s). So the Wi-Fi driver is not the cause.

Third run, with lockup detectors: kernel `7.4.0-rc1-a733lockup+` (f4 tree plus
`CONFIG_ARM64_PSEUDO_NMI`, the buddy hard-lockup detector and the hung-task detector; build
`../wt/build-f4c`). It was installed with `lab/prep-lockup-entry.sh` as extlinux entry 10
`trixie-lockup` (Debian trixie root, finding 0013). Kernel arguments: `softlockup_panic=1
hung_task_panic=1 nmi_watchdog=1 irqchip.gicv3_pseudo_nmi=1 softlockup_all_cpu_backtrace=1
hardlockup_all_cpu_backtrace=1 panic=0 loglevel=8`, Wi-Fi blacklisted. Command:
`eth-soak` rehearsal (`SOAK_SECONDS=120 CHUNK=30`) on 2026-12-03 00:58
(`logs/20261203-005814-semtx-eth-soak`, copy in `freeze-3-lockup-detectors/`).

The board stalled in the first chunk, a few seconds after iperf3 started. This time the
detectors printed the state before the panic:

1. `rcu: INFO: rcu_preempt self-detected stall on CPU` (CPU0, 5433 ticks).
2. `watchdog: BUG: soft lockup - CPU#1 stuck for 26s! [iperf3:398]`, then
   `Kernel panic - not syncing: softlockup: hung tasks`.

- **CPU1** (`iperf3`) spins in `queued_spin_lock_slowpath` ← `__lock_sock_fast` ←
  `tcp_get_info` ← `getsockopt(TCP_INFO)`. It waits for the socket lock and is only a victim.
- **CPU0** (`ksoftirqd/0`) holds that socket: NAPI RX (`stmmac_napi_poll_rx`) → TCP ACK →
  `tcp_write_xmit` → `stmmac_xmit` → `dwmac4_rd_prepare_tx_desc+0x14`.
- CPUs 2–7 are idle.

CPU0 was sampled twice, by the RCU stall dump and by the soft-lockup NMI backtrace about 26 s
later. **Both register dumps are identical, including `pc`, `sp`, `x0`–`x29`.** So the CPU is not
looping in software. It sits on one instruction. With `addr2line`/`objdump` on
`../wt/build-f4c/vmlinux`:

- `pc` = `dwmac4_rd_prepare_tx_desc+0x14` = `ldp w2, w8, [x0, #8]`. This is the read of `des2`/`des3`
  of a TX descriptor (`addr2line`: `dwmac4_descs.c:317`; the loads come from lines 312–314, `p->des3` and `p->des2`). `x0 = 0xffff800082cc5ec0` is the
  descriptor in the DMA-coherent ring (vmalloc address, non-cacheable mapping).
- `lr` = `stmmac_xmit+0x4c0` (`stmmac_main.c:4971`), the fragment loop with `i = 0` (`x28 = 0`).

**Working hypothesis:** a plain CPU read of the GMAC descriptor ring in DRAM never completes. The
bus path between the CPU and memory, which the GMAC DMA also uses, is stuck. This is a bus-level
hang, not a driver logic bug. The pseudo-NMI can still interrupt the CPU, and the load restarts
after it. That fits the earlier "freeze without oops": with no detectors, nothing prints.

Compared with the BSP DT (`0004-bsp/21-dt-completo.dts`): `snps,fixed-burst`, `wr_osr_lmt 0xf`,
`rd_osr_lmt 0xf` and `blen 256 128 64 32 16 8 4` are the same. **Correction (2026-12-06):** the BSP
`stmmac-axi-config` also has `snps,lpi_en`, which mainline lacks. The first comparison missed it; see
"Register comparison" below. Other differences:

- Clocks: BSP `stmmaceth, pclk, phy, ptp_ref` (with `assigned-clock-rates` 25 MHz on the PHY
  clock) vs mainline `stmmaceth, mbus, ptp_ref`.
- BSP `snps,en-tx-lpi-clockgating` and `aw,soc-phy-clk-en`.
- BSP driver `sunxi-gmac-210` vs mainline `dwmac-sun55i`.
- Mainline binds the `Generic PHY` driver, while the BSP uses the Maxio driver.
- MBUS/DRAM settings that the BSP sets outside the GMAC node.

Not yet known: whether the BSP kernel survives the same soak. That is option (a) of 2026-12-02,
and it would separate a hardware/firmware cause from a mainline one.

### Same soak on the BSP and on mainline (2026-12-06)

Both runs use the same board, cable, switch and iperf3 server (VM `10.1.50.102`), and the same
`eth-soak.sh` with `SOAK_SECONDS=1800 CHUNK=300`, Wi-Fi blacklisted. The serial adapter was not
connected, so each run was started over SSH with its output written on the VM. A board freeze shows
up as the SSH session timing out and pings failing. Mainline was booted by temporarily setting
`default trixie-lockup` in the test card's `extlinux.conf`, restored to `default seguro` afterwards.

| kernel | start | result | evidence |
|---|---|---|---|
| BSP `5.15.147-10-a733` (entry `seguro`) | 12:14 | **PASS**: 6/6 chunks, TX 931 / RX 933 Mbit/s, carrier_changes 1, GMAC dmesg clean, 63–67 °C. Counters: `rx_dropped` +6, `mmc_rx_fifo_overflow` +14 | `bsp-vs-mainline-20261206/bsp/` (`logs/20261206-121405-bsp-eth-soak`) |
| mainline `7.4.0-rc1-a733lockup+` (entry `trixie-lockup`) | 12:45:23 | **FREEZE** about 40 s in: SSH `Timeout, server 10.1.50.116 not responding` at 12:46:03, no ping | `bsp-vs-mainline-20261206/mainline/` (`logs/20261206-124522-mainline-eth-soak`) |

The freeze does not happen on the BSP kernel under the same load for 30 min. On mainline it
reproduces within a minute. **The cause is on the mainline side** (driver, DT or clock/bus setup),
not the board hardware, the cable or the network. Next: compare the BSP and mainline GMAC setup
(the list above) and test one change at a time on entry 10.

### Register comparison, BSP vs mainline (2026-12-06)

`lab/testes/gmac-regs.sh` dumps, read-only through `/dev/mem`, the GMAC0 MAC/MTL/DMA registers,
the glue block at `0x4508000` and the CCU MBUS/GMAC clock registers. It skips the MMC counters.
It ran with eth0 up and idle on both kernels (`gmac-regs-20261206/{bsp,mainline}.txt`). Differences:

| register | BSP | mainline | meaning (stmmac `dwmac4*.h`, `ccu-sun60i-a733.c`) |
|---|---|---|---|
| `DMA_SYS_BUS_MODE` `0x1004` | `0x8f0f08ff` | `0x0f0f08ff` | bit 31 `DMA_AXI_EN_LPI`, set from `snps,lpi_en` in the BSP `stmmac-axi-config`; missing in mainline |
| CCU `0x1410` gmac0-phy | `0x80000005` (on, 150 MHz / 6 = 25 MHz) | `0x00000000` (off) | clock output to the PHY; the board has its own 25 MHz crystal next to the PHY (`docs/fontes.md`) |
| CCU `0x5e0`, `0x5e4` | `0xf0050003`, `0x805` | `0xf0000000`, `0x800` | MBUS gates of other masters; the GMAC0 gate (`0x5e4` bit 11) is on in both |
| MAC `0x0dc` 1 µs tick | `0x19` | `0xc7` | follows the CSR clock rate as each kernel reports it |
| MTL `0xd30` RxQ0 op mode | `…c4a0` | `…c4e0` | bit 6 (do not drop TCP/IP checksum-error frames) |
| DMA ch0 `0x1134` IRQ enable | `0xd041` | `0xd1c1` | mainline also enables RBU and RS interrupts |
| hash/VLAN `0x010`, `0x014`, `0x050`, `0x060`, ring addresses | differ | | multicast filters and buffer addresses; not configuration |

The `DMA_AXI_EN_LPI` bit lets the GMAC AXI master answer the interconnect's low-power request
(the AXI low-power handshake). If the bus asks and the master never answers, a stall on the bus
path is a plausible result. That fits the CPU load that never completes. This is the first
candidate to test, because it is a DT-only change.

**Tested, rejected (2026-12-06 13:18).** The DTB of entry 10 was replaced by the same DTB plus
`snps,lpi_en;` in `stmmac-axi-config`. Source: `../wt/out-f4c-lpi/a.dts`, md5 `ebd92b4c…`. On the board,
`DMA_SYS_BUS_MODE` read `0x8f0f08ff`, as on the BSP. The same 30 min soak froze about 40 s in, like
before (`lpi-en-20261206/`, `logs/20261206-131810-mainline-lpi-eth-soak`). The original DTB
(`fab0bda1…`) and `default seguro` were restored. The AXI LPI bit is not the cause.

### What triggers the freeze (2026-12-06)

These runs were on mainline entry 10 (`7.4.0-rc1-a733lockup+`, original DTB `fab0bda1…`, no Wi-Fi).
They used `lab/run-sem-serial.sh`, with no serial adapter. A freeze means the SSH session died and
6 pings in a row failed. Logs are in `isolation-20261206/<run>/`.

| run | load | result |
|---|---|---|
| A | 8 × `memtester 700M 1` (5.6 GB), no network load, 300 s | OK (no failure reported) |
| B | `iperf3 -R` (board receives only), 300 s | OK: 939 Mbit/s, 32.8 GB, 176 retransmits |
| C | `iperf3` (board sends only), 300 s | OK: 939 Mbit/s, 32.8 GB, 9935 retransmits |
| D | `iperf3 --bidir` after `ethtool -K eth0 sg off tso off gso off gro off` | **FREEZE** after 51 s |
| E | `iperf3 --bidir` with the GMAC IRQs set to CPU2 | **FREEZE** after 51 s; the affinity printout did not reach the VM, so whether the move took effect is unconfirmed |

Before D, all three GMAC interrupts (`eth0:mac`, `eth0:tx-0`, `eth0:rx-0`, GIC SPI 172/173/174) fired on
CPU0. **The freeze needs both directions at once.** Each direction alone at line rate, and heavy
DRAM load without network, run 300 s cleanly. Segmentation and receive offloads do not matter.
On the BSP, `--bidir` runs 30 min without a problem.

Two more `--bidir` runs (180 s each) changed the bus and clock setup:

| run | change | result |
|---|---|---|
| F | DTB with `wr_osr_lmt`/`rd_osr_lmt` 1 and `blen` 16/8/4 (`F-axi-osr1-blen16.dts`, md5 `71827fdd…`); `DMA_SYS_BUS_MODE` read `0x0101080f` | **FREEZE** after 51 s |
| G | CCU written to the BSP values right before the test: `0x1410` gmac0-phy 25 MHz on, `0x5e0` and `0x5e4` extra MBUS gates. Bits 16/18 of `0x5e0` did not stick (`0xf0000003`) | **FREEZE** after 51 s |

The original DTB was restored after F. So neither the AXI burst/outstanding limits, nor AXI LPI, nor
the PHY clock output, nor the extra MBUS gates prevent the freeze. The remaining differences are in
the driver. Next: compare the BSP `sunxi-gmac`/`dwmac-sunxi` source with mainline stmmac on the
paths that differ in the register dump (MTL RX op mode bit 6, DMA ch0 IRQ enable RBU/RS). Then look
at the TX/RX DMA handling under simultaneous traffic.

### Root cause: MAC interrupt storm on RBU (2026-12-06)

**The freeze is a regression in mainline stmmac, commit 1b9707e6f1a9 ("net: stmmac: enable RPS and
RBU interrupts", v7.1).** Evidence in `root-cause-20261206/`. All runs used `lab/run-sem-serial.sh`
on entry 10, `iperf3 --bidir` against the VM.

**What the BSP driver is.** The BSP module is `sunxi_stmmac` 0.3.2 (`bsp/drivers/stmmac/dwmac-sunxi.c`,
radxa/allwinner-bsp `cubie-aiot-v1.4.8`, variant `allwinner,sunxi-gmac-210`) on top of the kernel's
own stmmac core. The core in radxa/kernel `allwinner-aiot-linux-5.15` differs from stock v5.15.147
only by PHY fixups (YT8531C/MAE0621A LEDs, MAE0621A EEE off) in `stmmac_main.c`. The glue matches the
mainline `dwmac-sun55i.c` setup for this variant: 32-bit host DMA width, SPH disabled, multi-MSI.
So the driver difference is the stmmac core, 5.15 vs 7.4.

**Ruled out first.** Pause frames off (`ethtool -A eth0 autoneg off rx off tx off`; the BSP links
with "flow control off"): FREEZE after 51 s. EEE: `ethtool --show-eee` reports "not supported", so
nothing to turn off (that run also froze after 51 s).

**The register difference that matters.** DMA ch0 interrupt enable (`0x4501134`): BSP `0xd041`,
mainline `0xd1c1`, i.e. mainline also sets bit 7 (RBU) and bit 8 (RPS). In stock v5.15.147 to v7.0
`DMA_CHAN_INTR_ABNORMAL(_4_10)` is AIE | FBE. Commit 1b9707e6f1a9 (v7.1, between v7.0 and v7.1 in
`dwmac4_dma.h`) adds RPS and RBU "so that the statistic counters can be updated".

| run | change | result |
|---|---|---|
| H | RBU/RPS cleared with `lab/testes/gmac-poke.sh 0x04501134 0x180 0` before the test, 180 s | **OK**, TX 907 / RX 689 Mbit/s |
| I | same, 600 s | **OK**, TX 898 / RX 695 Mbit/s |
| J | control (no poke), counters every 5 s | **FREEZE** after 63 s; `rx_buf_unav_irq` stays **0** |
| K | control, `/proc/interrupts` and DMA ch0 status logged every 1 s to the card with `sync` | **FREEZE** after 51 s; see below |
| L | kernel `out-f4d` with the fix below (no poke), 600 s | **OK**, TX 912 / RX 680 Mbit/s, `eth0:mac` **0** interrupts |

Run K (`macirq-1796579609.log`), the last two samples before the board died:

```
28.82 mac=0      rx=60   DMA ch0 status 0x00000404
30.23 mac=118585 rx=239  DMA ch0 status 0x000044c5   (AIS | RBU | RI | TBU | TI)
```

**Mechanism.** With multi-MSI the driver sets `DMA_BUS_MODE` INTM mode 1 (`dwmac4_dma.c`). Measured
here: the RBU abnormal event is not delivered on `eth0:rx-0` (the RX handler never counts it,
`rx_buf_unav_irq` 0) but on the common `eth0:mac` line. `stmmac_mac_interrupt()` only runs
`stmmac_common_interrupt()`: it does not read or clear the DMA channel status and always returns
`IRQ_HANDLED`, so the genirq spurious detector never disables it. The level interrupt stays asserted
and CPU0 is stuck taking it. That also explains the lockup-detector picture of 2026-12-03: the
interrupted softirq context (`dwmac4_rd_prepare_tx_desc+0x14`) never advances, so its registers are
identical 26 s apart. It was not a bus stall. RBU only happens when the RX ring runs dry, which needs
the CPU busy with TX at the same time: hence bidir only.

**Fix (tested, run L).** `patches/0007-net-stmmac-dwmac4-don-t-enable-RBU-RPS-interrupts-in.patch`:
in multi-MSI mode, `dwmac4_dma_init_channel()`/`dwmac410_dma_init_channel()` leave RBU and RPS
disabled, as before v7.1. Kernel `../wt/out-f4d` (`3f8bb8807` on `694cb6900`, same config and DTB
`fab0bda1…` as `out-f4c`), installed as entry 10. `checkpatch --strict`: only the unknown-commit
warnings (the local tree is shallow; the commit is in v7.1) and the usual `Assisted-by` false
positive. Upstream context: Luis Lang's "net: stmmac: dwmac4: mask interrupts…" (July 2026) fixes an
RPS storm during suspend after the same commit; it does not cover this runtime case. Another possible
upstream fix is to handle the DMA status in the MAC interrupt handler when multi-MSI is on. Which one
to send is for the netdev discussion (human gate).

**Root-cause fix (tested 2026-12-06, run M), now `patches/0007`.** Masking RBU/RPS (run L) only hides
the defect: in multi-MSI mode no abnormal DMA event is ever cleared on the MAC line. That includes
FBE (fatal bus error), which has been enabled since before v7.1: an FBE would storm the same way and
the TX channel would never be reset. `patches/0007-net-stmmac-service-DMA-channel-status-from-the-MAC-I.patch`
makes `stmmac_mac_interrupt()` also call `stmmac_dma_interrupt()`, the same per-channel servicing the
shared (non-MSI) handler does. RBU/RPS stay enabled, so the counters from 1b9707e6f1a9 work. Kernel
`../wt/out-f4e` (`ef8c1b078` on `694cb6900`, branch `t20/rbu-root-fix` of the f4 worktree, same
config and DTB as `out-f4c`).

| run | kernel | result |
|---|---|---|
| M | `out-f4e`, `iperf3 --bidir` 600 s, IRQ enable still `0xd1c1` | **OK**, TX 912 / RX 673 Mbit/s; `eth0:mac` 718 = `rx_buf_unav_irq` 718 (about 1.2/s); `rx_process_stopped_irq` 0 |

Each RBU now costs one MAC interrupt, which also confirms that RBU is signalled on that line.
Throughput is the same as with the mask (run L: 912/680). The mask variant is kept as
`alt-0007-dwmac4-mask-RBU-RPS-in-multi-MSI.patch` as a fallback for the netdev discussion. The 24 h
soak of run L was stopped by hand after 25 min (two 10 min chunks: 905/702 and 888/603 Mbit/s, 0 errors;
`*-semserial-soak24h-fix-f4d`) to test this fix instead.

## Static checks on the same kernel (Plan 0001 Phase 5)

Date: 2026-12-01. Tree: `../wt/f4` @ `75a2ef347`.

- `checkpatch.pl --strict` on our 9 upstream-bound commits: `4bc298529` and `3afd879a8` (GMAC0),
  `3acef6f20` (VBUS), `0367e836f` and `7daca11f3` (watchdog), and `5f0f4b376`, `7f47522b4`,
  `67ebdeeee` and `08a1fa23d` (SID/THS). Each one has only the expected `Assisted-by` warning and
  error. The two GMAC0 commits also had `Missing Signed-off-by`, because they predate decision 0009.
  `patches/0004` and `patches/0005` now carry the human's author line and `Signed-off-by` (decision
  0009). The kernel worktree commits will be updated when the series is prepared (Phase 6).
- `make CHECK_DTBS=y allwinner/sun60i-a733-cubie-a7a.dtb` (dtschema from `~/venv-dt`, 1 min 37 s;
  output in `0012-eth-validation/dtbs_check-f4.txt`). Nothing comes from our upstream-bound patches:
  - the `serdes@6c00000` / `syscon@6c00000` nodes (`allwinner,cadence-combophy`, `lane_invert`,
    `lane_remap`) and the DWC3 `clocks`/`clock-names` come from the LAB commit `75a2ef347`
    (Armbian combo PHY and DWC3 host, finding 0011). They go away when that commit is dropped;
  - `phy@6c80000` (`allwinner,sun60i-a733-combophy0`) comes from Alastair's USB 3.0 series
    (`ba37ca7d5`). The tree only has the `allwinner,sun60i-a733-combophy` binding from the PCIe
    series. This is a mismatch between the two upstream series, worth a report in Phase 6.

## 6 h soak of the root-cause fix, interrupted (2026-12-06)

Kernel `out-f4e` (`7.4.0-rc1-a733lockup+`, with `patches/0007`), entry `trixie-lockup`, no serial,
`lab/run-sem-serial.sh soak24h-rootfix-f4e 88200 'IPERF_SERVER=10.1.50.102 SOAK_SECONDS=86400
CHUNK=600 sh /root/a733-testes/eth-soak.sh'` (to be stopped at 6 h). Files:
`0012-eth-validation/soak6h-rootfix-f4e-20261206/`.

- Chunks 1–10 (0–6030 s, iperf3 `--bidir` 600 s each) were clean: TX 838–911, RX 602–713 Mbit/s,
  `rx_err=0 tx_err=0`, no carrier change after link-up, 56–63 °C.
- The runner then logged `RESULT FREEZE after 6105 s (ssh rc=255)` at 17:41:00.
- **Operator error at the same time.** At 17:40:18 an agent ran `lab/run-sem-serial.sh` by hand
  (log directory `20261206-174018-semserial-x`, empty and later removed) to check a code change. Its
  first step cannot reach the safe kernel (the board was on `trixie-lockup`) and power-cycles the
  board. The runner's freeze detector needs 6 failed pings at 10 s intervals (~60 s), which matches
  a power cut at about 17:40:20–17:40:30 and the 17:41:00 verdict. The plug has no log of its own,
  so the only record of the power cut is the agent session transcript.
- **Conclusion:** the run is not evidence of a freeze, but it is not a clean 6 h result either. A
  freeze in the 75 s between chunk 10 and the power cut cannot be strictly excluded. The fix is
  proven stable under bidirectional load for **1 h 40 min** (plus the 600 s runs above). A rerun was
  started and then cancelled by the human. The 24 h criterion moves to the release mixed-load soak
  (issue #55, DOD-STAB-02).

## Upstream

`patches/0007` was sent to netdev as `[PATCH net]` on 2026-12-06 with the human's express
authorization (decision 0013): https://lore.kernel.org/r/20261206201447.29596-1-paulojjj@gmail.com
(Message-ID `<20261206201447.29596-1-paulojjj@gmail.com>`).

### Duplicate: the fix was already in `net` (2026-12-06)

Maxime Chevallier (stmmac maintainer) answered that the same storm was fixed in `net` on 2026-11-18,
**686b5f47f8cc** "net: stmmac: Clear DMA errors for multi-channel interrupts"
(https://lore.kernel.org/netdev/20261113103236.2184751-1-maxime.chevallier@bootlin.com/), same
`Fixes: 1b9707e6f1a9`. Our base (sunxi/for-next on v7.4-rc1) does not contain it, and the
investigation compared against the BSP 5.15 only. With the human's authorization we replied asking
to drop our patch (Message-ID `<20261206220504.26029-1-paulojjj@gmail.com>`). No further reply as of
2026-12-07 (`b4 mbox`, 3 messages in the thread).

**Lab test of the upstream fix (run N).** Kernel `out-f4f` = consolidated `694cb6900` + Maxime's
patch instead of our 0007 (same code as 686b5f47f8cc, only line offsets differ), entry
`trixie-lockup`, no serial: `iperf3 --bidir` 600 s **OK**, TX 906 / RX 504 Mbit/s,
`eth0:mac` 395 = `rx_buf_unav_irq` 395, `rx_process_stopped_irq` 0, `fatal_bus_error_irq` 0.
Log: `0012-eth-validation/upstream-fix-20261206/20261206-184834-semserial-maxime-fix-bidir/`.
Single run; the RX figure is tracked in #60.

**Now (#67):** Maxime's v3 is `series.txt` item 10 (applied with `b4 shazam`, like the other
external series); `patches/0007` is gone. Our withdrawn patch is kept for history in
`0012-eth-validation/upstream-fix-20261206/withdrawn-0007-service-DMA-channel-status-from-the-MAC-IRQ.patch`.
Drop item 10 when the base contains 686b5f47f8cc. Lesson recorded in `.claude/agents/upstream.md`
(mandatory duplicate check before any send) and `.claude/agents/pesquisador.md` (watch netdev).
