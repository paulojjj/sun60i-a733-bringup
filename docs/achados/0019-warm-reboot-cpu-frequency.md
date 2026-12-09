# 0019 — Warm reboot on the release kernel: failures were the harness and USB media; CPU frequency has no effect (DOD-BOOT-03)

Date: 2026-12-08/09. Kernel: release r7 `7.4.0-rc6-a733bringup-r7+` (commit 2039efc) on the trixie
root. Tool: `lab/run-reboot.sh --profile trixie reboot N out`.

## 2026-12-08: 17/20 (`logs/20261208-183421-reboot-reboot`)

Every one of the 18 reboots where the kernel printed `reboot: Restarting system` was followed by
BOOT0 (`HELLO! BOOT0 is starting!`). None of the three failures is the issue #10 mode (kernel
restarts, BOOT0 never starts):

| time | what the serial log shows | cause |
|---|---|---|
| 18:44 | the per-boot check command arrived with lost characters (`/root/a733-tet.sh`), the shell waited in a `>` continuation, and `systemctl reboot` was typed into it: the reboot never ran | harness: long command on the serial console while the kernel printed (Bluetooth, regulator messages) |
| 18:50 | U-Boot: `EHCI timed out on TD`, `Can't read GPT Entries` while scanning the USB disks; the extlinux menu came too late | U-Boot scanning USB storage (four disks attached for USB-01) |
| 18:56 | Linux: `uas_eh_abort_handler`, `I/O error, dev sdd`, `usb 4-1: device not accepting address 3, error -71` on the A-DATA SSD; the boot checks hung | the USB 3 SSD (UAS) on the USB 3 port: the same instability the human reported for this SSD |

`run-reboot.sh` counted the 18:44 case as "no BOOT0" (#10). It now tells the two apart: a reboot
counts as #10 only when `reboot: Restarting system` was printed (`METRIC reboot_not_run` for the
rest), and the per-boot checks run from a file (`lab/testes/boot-check.sh`), so the command typed
on the serial console is short.

## 2026-12-09: CPU frequency at reboot time

The human reported that on another board a warm reboot failed with the CPU above ~500 MHz.
`lab/testes/reboot-at.sh` sets the cpufreq governor of both clusters, prints the frequency and
runs `systemctl reboot` (`REBOOT_AT=max|min`):

| run | CPU at reboot | result |
|---|---|---|
| `logs/20261209-074729-reboot-reboot` | `performance`: policy0 (A55) 1794000 kHz, policy6 (A76) 2002000 kHz | 10/10, `no_boot0 0`, `reboot_not_run 0` |
| `logs/20261209-075423-reboot-reboot` | `powersave`: 416000 kHz on both clusters | 10/10, `no_boot0 0`, `reboot_not_run 0` |

With 18/18 earlier reboots at the idle governor's choice, that is 38/38 warm reboots that reached
BOOT0 on r7. The frequency of the CPU when the watchdog resets the SoC makes no difference here:
BOOT0 programs the CPU PLL and the PMIC itself.

## Consequences

- BOOT-03 needs a clean 20/20 run with the new harness; the U-Boot USB scan delay and the SSD
  errors are separate problems (USB storage, not reboot).
- U-Boot's USB scan before the menu costs time with several disks attached; the console timeout or
  the U-Boot boot order may need a look if USB disks stay attached during campaigns.
