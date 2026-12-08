# 0020 — DOD-USB-01: read speed relative to the BSP with the same device

- **Date:** 2026-12-08
- **Decided by:** the product role (threshold refinement, `docs/definicao-de-pronto.md` §1). The
  capability and the `must` priority do not change. The human can overrule this decision; the
  alternative is option (a) below.

## Context

DOD-USB-01 required USB 3 ≥ 137 MB/s and USB 2 ≥ 32 MB/s read. Those floors are absolute numbers
measured in finding 0011 with other devices, which are no longer in the lab. With the human's USB 3
stick in the USB 3 port (finding 0018, PR #147), the release kernel r7 links at SuperSpeed and all
4 ports enumerate. Every stick measured on both kernels reads faster on r7 than on the BSP
(same device and port, matched by serial: 109 vs 96, 38 vs 33, 31 vs 28 MB/s), but none reaches the absolute floors, **on either kernel**. So
the floors measure the stick, not the kernel.

Options:
- (a) keep the absolute floors: needs faster sticks (spending money = human gate);
- (b) compare with the BSP using the same device and port (chosen).

## Decision

Option (b). DOD-USB-01 passes when:
1. each of the 4 USB-A ports enumerates a disk;
2. the USB 3 port links at 5000M (`lsusb -t` / sysfs `speed`);
3. sequential read on each port is ≥ 90 % of the BSP read with the **same device on the same port**,
   measured in the same session.

Reference: measured BSP baseline in this project (the practice of §2: market numbers are not
invented; the vendor BSP is the reference). The 90 % share follows DOD-ETH-03 (decision 0012, D6).

## Consequences

- `lab/testes/usb-vbus.sh` (or its BSP counterpart) records device ID, port, link speed and read
  speed on both kernels; the manager checks that the devices match.
- The absolute numbers of finding 0011 stay as information, not as pass thresholds.
- A device the BSP cannot read (no block device at read time) has no baseline: its port counts as
  enumerating on mainline, and its read speed is recorded as information.
- `usb-vbus.sh` no longer fails on absolute speed floors; it reports the read speed as a `METRIC`
  and fails only on enumeration (4 disks) and the USB 3 link. The BSP comparison is a separate run
  (`lab/run-seguro.sh usb-vbus`), recorded in a finding.
- If faster USB 3 media is bought later, the result is recorded but the criterion does not change.
