# 0018 — USB read speed: release r7 vs BSP with the same devices (DOD-USB-01)

Date: 2026-12-08. Board: Cubie A7A V1.10, lab card. Same four USB sticks on both kernels; the
human moved a USB 3 stick ("USB 3.0 FD", 62 GB, `154b:00ed`) to the USB 3 port.

## Runs

| kernel | log | command |
|---|---|---|
| release r7 `7.4.0-rc6-a733bringup-r7+` (commit 2039efc, trixie package) | `logs/20261208-101534-2039efc198a2` | `lab/run.sh --profile trixie out usb-vbus` |
| BSP `5.15.147-10-a733` | `logs/20261208-102603-seguro-usb-vbus` | `lab/run-seguro.sh usb-vbus` |

Copies of the test output: `docs/achados/dados-usb01-20261208/`.

## Result (`dd` read 128 MiB, MB/s; devices matched by capacity in dmesg)

| device | link | r7 | BSP |
|---|---|---|---|
| 62.0 GB "USB 3.0 FD" (USB 3 port) | 5000M | **114** | 99 |
| 15.5 GB | 480M | **38** | 35 |
| 1.00 GB | 480M | **31** | 28 |
| 16.0 GB | 480M | 11 | not measured (enumerated after the BSP test had counted 3 disks) |

- **SuperSpeed works on mainline:** `usb3_link PASS 1 SuperSpeed` on r7.
- **All 4 ports enumerate on r7** (`usb_enumerate PASS 4 disks`).
- On every device measured on both kernels, mainline r7 reads at least as fast as the BSP
  (+15 %, +9 %, +11 %).
- The criterion's absolute floors (USB 3 ≥ 137 MB/s, USB 2 ≥ 32 MB/s, finding 0011) came from other
  devices. These sticks do not reach them on the vendor kernel either, so the shortfall is the
  sticks, not the kernel. The 16.0 GB stick at 11 MB/s has no BSP figure yet.

## Limits

- One run per kernel, cold cache (the test drops caches), no repetition.
- The BSP log counted 3 disks because the fourth stick enumerated after the check.
