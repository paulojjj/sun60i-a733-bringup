# Draft 0017 — Tested-by for "clk: implement sync_state support" v4 (Brian Masney)

Status: **draft, NOT sent**. Needs the second agent's check, then the human's review and authorization for this exact e-mail (rule 4).

## Existing work, 2026-12-27
- linux-clk archive fetched today: v4 (2026-12-06) is the newest version. No later version, not in clk-next, linux-next or mainline
  (checked 2026-12-26). Review comments of 2026-12-22 (Danilo Krummrich) ask for documentation and an unneeded export; they do not
  change the behaviour tested here.
- Nobody reported a test on Allwinner in the thread.

## Test (finding 0042, `docs/achados/dados-a7z-20261227/`)
- Kernel: the a7z4 source (tree dfec77e461fb: v7.4, A733 series from the lists, LAB patches) plus the 9 patches, applied with `git am -3`; same
  configuration. The control is a7z4 itself.
- The hang: one boot without the series (2026-12-26), three with it.
- Not covered: interconnect (`CONFIG_INTERCONNECT` is off), power domains beyond booting, other boards.

## Recipients
Reply-all to the cover letter `<20261206-clk-sync-state-v4-0-5990a685ecc6@redhat.com>` (To and Cc as there, Brian Masney in To), plus
linux-sunxi@lists.linux.dev. From: Paulo José Rolim Braga Filho <paulojjj@gmail.com>. Plain text.

## E-mail

```
Subject: Re: [PATCH v4 0/9] driver: core: add a shared sync_state helper for clocks, interconnects, power domains

Hi Brian,

On Sun, 06 Dec 2026 20:49:33 -0500, Brian Masney wrote:
> and every relevant framework gets a chance to run its sync_state
> handling once all consumers of dev have probed.

Thank you for this series. It fixes a boot hang on my Radxa Cubie A7Z
(Allwinner A733, sunxi-ng clock driver).

earlycon does not hold the clock of its UART. If the UART driver has not
probed when the unused clocks are disabled, that clock goes off while
earlycon is still printing, and the board hangs. To make this happen on
every boot, I kept 8250_dw from probing with
initcall_blacklist=dw8250_platform_driver_init, and booted with
"earlycon keep_bootcon":

  without the series:                      hangs (1 boot)
  without the series, clk_ignore_unused:   boots (1 boot)
  with the series:                         boots (3 boots)

With the series, the log shows why:

  sun60i-a733-ccu 2002000.clock-controller: sync_state() pending due to 2500000.serial

In a normal boot, unused clocks are still disabled: clk_summary shows the
same hardware state with and without the series, except for three clocks
of the SD card controller, which go on and off at run time.

The kernel is v7.4 with A733 patches that are not merged yet.
CONFIG_INTERCONNECT is off, so I only tested the clock part.

Tested-by: Paulo José Rolim Braga Filho <paulojjj@gmail.com> # clk, Radxa Cubie A7Z

Best regards,
Paulo
```
