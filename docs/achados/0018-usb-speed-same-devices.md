# 0018 — USB read speed: release r7 vs BSP with the same devices (DOD-USB-01)

Date: 2026-12-08. Board: Cubie A7A V1.10, lab card, the same four USB sticks in the same ports on
both kernels. The human moved a USB 3 stick to the USB 3 port.

`lab/testes/usb-vbus.sh` prints a `DEVICE` line for each disk at read time (port, USB ID, serial,
size, model, link). Disk names (`sda`…) are not stable, so devices are matched by **serial and
port**, never by name. An earlier version of this finding matched them by boot-time names and was
wrong (#147 review).

## Runs

| kernel | log | command |
|---|---|---|
| release r7 `7.4.0-rc6-a733bringup-r7+` (commit 2039efc, trixie package) | `logs/20261208-131549-2039efc198a2` | `lab/run.sh --profile trixie out usb-vbus` |
| BSP `5.15.147-10-a733` | `logs/20261208-130613-seguro-usb-vbus` | `lab/run-seguro.sh usb-vbus` |

Copies of the test output: `docs/achados/dados-usb01-20261208/`.

## Result (`dd` read 128 MiB, `iflag=direct`, MB/s)

| port | device (USB ID, serial suffix) | link | r7 | BSP | r7 / BSP |
|---|---|---|---|---|---|
| 2-1 (USB 3 port) | PNY USB 3.0 FD 15.5 GB (`154b:00ed`, …AAA07) | 5000M | 109 | 96 | 114 % |
| 1-1.2 (hub) | PNY USB 3.0 FD 62 GB (`154b:00ed`, …B5233) | 480M | 38 | 33 | 115 % |
| 1-1.3 (hub) | Lexar 16 GB (`05dc:a81d`, …E7QB) | 480M | 31 | 28 | 111 % |
| 1-1.1 (hub) | Kingston DataTraveler 2.0 1 GB (`13fe:1d00`, …1341) | 480M | 11 | no disk at read time | — |

- **SuperSpeed works on mainline:** `usb3_link PASS 1 SuperSpeed` (port 2-1).
- **All 4 ports give a disk on r7** (`usb_enumerate PASS 4 disks`). On the BSP the Kingston stick
  is seen by `usb-storage` on 1-1.1 but has no block device when the test reads (3 disks).
- Every device measured on both kernels reads **11–15 % faster on r7** than on the BSP.
- The Kingston stick is an old 1 GB USB 2.0 stick; 11 MB/s is its own speed (no BSP figure to
  compare).
- The absolute floors in the original criterion (USB 3 ≥ 137 MB/s, USB 2 ≥ 32 MB/s, finding 0011)
  came from other devices. These sticks do not reach them on the vendor kernel either.

## Limits

- One run per kernel, no repetition.
