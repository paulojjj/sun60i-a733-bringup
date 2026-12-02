# 0013 — Debian 13 (trixie) root for the mainline kernel (#31)

Date: 2026-12-02. Kernel: `7.4.0-rc1-a733bringup+` (`/boot/trixie`, copy of the test kernel at
repo commit b7e587e).

## Card layout (mmcblk0, 59700 MiB)

| Part | Start (sector) | Size | Content |
|---|---|---|---|
| p1 | 32768 | 16 MiB | Radxa `/config` |
| p2 | 65536 | 300 MiB | ESP |
| p3 | 679936 | 10 GiB | Radxa Debian 11 (BSP safe entry and the older test entries); PARTUUID unchanged |
| p4 | 21651456 | 20 GiB | Debian 13.8 trixie, PARTUUID `18ecec53-0398-e049-a411-f8aa93d460f2` |
| — | — | ~27 GiB | free |

## How

1. Backup on the lab VM: `~/a733-backup/20261202-021910-pre-resize/`.
2. `lab/resize-initrd.sh` (on the board) builds a busybox initramfs; one boot of the test kernel with
   it ran `e2fsck`, `resize2fs`, `sfdisk` with the root unmounted (`resize-serial.log`, "RESIZE: DONE").
   The temporary extlinux entry was removed afterwards: booting it again would append a p5.
3. `lab/prep-trixie.sh --mkfs` (on the board, safe kernel). bullseye's debootstrap and keyring are
   too old, so both come from trixie (`dpkg -x` into `/root/trixie-tools/root`).

## Result

- Extlinux entry **9 `trixie`**; `default` is still `seguro`.
- `boot-trixie-serial.log`: Debian 13 boots, autologin on ttyS0, `systemctl is-system-running` =
  running, no failed units; eth0 10.1.50.116 (DHCP, NetworkManager); iperf3 938 Mbit/s.
- `net.ifnames=0` keeps `eth0`/`wlan0`, which the lab scripts use (without it: `end0`, `wlx…`).
- Not done: the trixie modules are a copy; after a new test kernel, re-run `prep-trixie.sh`
  (without `--mkfs`) to refresh `/boot/trixie` and the modules.
