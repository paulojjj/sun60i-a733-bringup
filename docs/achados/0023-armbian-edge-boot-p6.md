# 0023 — Armbian trixie edge (7.3.8-edge-sun60iw2) boots from p6 via the vendor U-Boot

Date: 2026-12-09. Logs: `docs/achados/dados-0023/` (serial.log, collect.txt, dmesg-full.txt,
extra.txt, step*.log, table-*.txt). Image: `Armbian-unofficial_27.02.0-trunk_Radxa-cubie-a7a_trixie_edge_7.3.8_minimal.img`
(armbian/build 91816c9, user-built). Milestone M6 step 2 (decision 0021, DOD-ARM-01 partial).

## Setup
- Card layout (human change before the write): p5 shrunk to 10 GiB, p6 = start 84566016,
  37697536 sectors (18 GiB), PARTUUID d9f200bc-63d5-1d4c-8735-d7a9918c1e87. p1-p5 partition lines
  identical before and after this work (`table-before-step2.txt` vs `after-return.txt`).
- Image ext4 root (offset 32 MiB, 644 x 4 MiB) written to p6 by the coordinator; e2fsck -f clean,
  resize2fs to 4712192 x 4k blocks (18 GiB).
- Boot: the board's own vendor U-Boot, new extlinux entry `armbian` (menu number 14) on p3:
  `/boot/armbian/{Image,initrd.img,sun60i-a733-cubie-a7a.dtb}` copied from p6 `/boot`
  (Image is the uncompressed 71 MB arm64 Image; initrd raw gzip, not uInitrd).
  append: `root=PARTUUID=d9f200bc-... rootwait rw rootfstype=ext4 console=ttyS0,115200 earlycon
  panic=10 consoleblank=0 clk_ignore_unused coherent_pool=2M swiotlb=65536` (Armbian boot.cmd args;
  `loglevel=1` and `console=tty1` not used). Backup: `/boot/extlinux/extlinux.conf.bak-armbian-20261209`.
  `default seguro` kept. No U-Boot, SPI, eMMC or boot area written.
- Root prepared: root's authorized_keys from the safe root, `/root/.not_logged_in_yet` removed,
  serial autologin drop-in `serial-getty@ttyS0.service.d/zz-lab-autologin.conf`. ssh.service was
  already enabled. No password set.

## What booted
- Kernel banner `Linux version 7.3.8-edge-sun60iw2 (build@armbian) ... #1 SMP PREEMPT Sun Dec 6 00:19:17 UTC 2026`.
- Root `/dev/mmcblk0p6` ext4, model `Radxa Cubie A7A`, autologin on ttyS0 reached; `systemctl --failed`: 0 units.
- armbian-resize-filesystem ran: no partition change ("designed for expanding only"), fs already full size.

## What works (facts from this boot)
- Ethernet: `end0` (dwmac-sun55i, Generic PHY, irq=POLL), 1000/Full, MAC 2a:d0:a6:a1:87:bc
  (driver draws a random MAC, systemd then sets this stable one). IPv6 SLAAC worked at boot; ssh
  over IPv6 worked. First boot: no DHCPv4 address for ~3 min, got 10.1.50.110 right after
  `networkctl reconfigure end0` (observed during the session, **not logged**: networkd debug
  logging was only enabled at the reconfigure). No iperf3 in the minimal image (no throughput test).
- Wi-Fi: AIC8800D80 (USB a69c:8d81) with out-of-tree aic8800_fdrv; `wlan0` present, scan found 15 BSS.
  dmesg: `aic_userconfig_8800d80.txt file failed to open`, `aic_load_fw ... probe failed with error -1`
  (interfaces 0 and 2, after firmware load), permissive custom regulatory rules, trace_printk debug notice.
- Bluetooth: hci0 UP RUNNING (aic_btusb).
- USB: xHCI USB2 root with the 1a40:0101 hub (3 flash drives + AIC8800); xHCI SuperSpeed root at
  10000M with the A-DATA SD600Q at 5000M; EHCI/OHCI roots present.
- Thermal: 5 zones (cpub, ddr, npu, cpul, gpu) 60.5-62.9 C idle.
- Regulators: full AXP tree in regulator_summary (vdd-cpub/cpul 800 mV, vcc-dram 1080 mV,
  vcc09-vdd2l 1075 mV, vdd-gpu 800 mV, wifi-3v3/wifi-en, pcie-3v3, vcc5v0-usb20/usb30-otg).
- PCIe: sun60i-a733-pcie probes, `Device not found` (no device fitted), root port 1f6d:abcd.
- RTC hym8563 present (`no valid clock/calendar values`, no battery). Memory 7850 MiB, zram swap 3925 MiB.

## Differences vs our r10 (from docs/limitations.md; not measured side by side today)
- No cpufreq in Armbian edge (no policy* in sysfs); r10 has the LAB-only CPU PLL driver + OPPs.
- PCIe driver is built and probes in Armbian; our release has CONFIG_PCIE_SUNXI off (#62).
- Interface name `end0` (predictable naming) vs `eth0` (net.ifnames=0) on r10; networkd+netplan vs NetworkManager.
- Ethernet PHY in polling mode (irq=POLL); no ethernet RX/TX IRQ affinity tuning.
- GPU power domain and HDMI/DRM present (sun4i-drm: no crtc/sizes, headless).
- Same out-of-tree AIC8800 approach for Wi-Fi/BT.

## DHCPv4 repeatability (4 cold boots, same day)
Entry `armbian`, no `networkctl reconfigure`. Logs: `dados-0023/dhcp/` (journal `-o short-monotonic`
and dmesg per boot; the `lease=no` flag in `run.log` is a script bug: ANSI colours in `ip -br`
broke its match, the table comes from the journals). Times in s since kernel start.

| Boot | Lease | Link UP (dmesg 1G) | DHCPv4 lease | Carrier to lease | Failed units |
|---|---|---|---|---|---|
| 1 | yes | 146.61 | 149.33 | 3.0 s | 0 |
| 2 | yes | 145.69 | 147.92 | 2.6 s | 0 |
| 3 | yes | 145.15 | 147.96 | 2.9 s | 0 |
| 4 | yes | 145.10 | 147.25 | 2.5 s | 0 |

networkd configured end0 before link-up every time. All 4 boots spent ~90 s in the initramfs:
the USB3 SD600Q SSD logged `Spinning up disk...`, then `not responding`, then
`Timed out while waiting for udev queue to empty`. The first (failing) boot had no such delay,
so networkd started much earlier there.

## Open
- First-boot DHCPv4 miss: 0/4 repeats; cause unknown (no debug log of the failing boot).
  Next attempt: boots without the SD600Q and with networkd debug logging enabled.
- ~90 s initramfs delay from the SD600Q on USB3 (known unstable on this board).
- No throughput, soak or reboot campaign done.
