# Draft 0004: Tested-by for "phy: sun4i-usb: A733 USB PHY binding and OTG bus clock" v4

Status: **NOT TO BE SENT** (human decision 2026-12-14: no Tested-by without reproducing the failure; see finding 0028).
an express authorization for it (CLAUDE.md rule 4, decision 0013).

## Duplicate check (CLAUDE.md global rule), 2026-12-14

- Thread on lore (`b4 mbox`): cover + 3 patches, a sashiko-bot review of 2/3 (two Low items) and
  Alastair D'Silva's Tested-by on an OrangePi 4 Pro (2026-12-13). No v5. No Tested-by on a Radxa
  Cubie A7A yet.
- Our report adds a second board (Cubie A7A), a 60-reboot run and a different base.

## Evidence

- Kernel: r12 `7.4.0-rc6-a733bringup-r12+`, branch `t/m7-step2-sun4i-usb-v4` (commit 2681330):
  r11 (v7.4-rc6 + sunxi/for-next c9700803 + the A733 series in `series.txt`) with this v4 as
  `series.txt` item 11, instead of Alastair D'Silva's USB 2.0 host v1 binding/driver (profile
  0014/0017). The DT node is Alastair's v1 one: `allwinner,sun60i-a733-usb-phy` alone, three clocks
  (`usb0_phy`, `usb1_phy`, `bus` = `CLK_BUS_OTG`). EHCI1/OHCI1 enabled, EHCI0/OHCI0 disabled.
- Device: Kingston DataTraveler 2.0 (13fe:1d00) in the lower USB-A port (USB 2 pair = EHCI1/OHCI1).
- Campaign: `SOFT=1 lab/run-reboot.sh --profile trixie reboot 60 out-r12`,
  `logs/20261213-235849-reboot-reboot` (2026-12-13 23:58 to 2026-12-14 00:27, UTC-3).
  - 60/60 warm reboots (`systemctl reboot`), 0 power cycles, 0 missing BOOT0.
  - Per-boot record on 56 boots. The other 4 are the serial harness problem of #159 (command lost
    or truncated on the serial shell: r09, r17, r33, r51); the next reboot worked in all 4.
  - On all 56: the stick on EHCI1 at 480M, 0 enumeration errors on EHCI1 and OHCI1
    (`error -62/-71/-110`, `device descriptor read`, `unable to enumerate`), no fallback to OHCI1.
  - Same boots: `xhci1_hcrst_ms` 0.2 on 56/56 (DWC3 path, LAB 0040/0041 unchanged; finding 0021).
- One EHCI1/OHCI1 unbind/rebind on r12: the stick came back at 480M.
- Not done: cold boots, a control run with the old reset/SIDDQ order on this board, `dtbs_check`
  of the node against the v4 binding, PHY0 (no PHY0 consumer on the A7A).

## Open point (not in the e-mail)

`bus-otg` `clk_enable_count` is 1 on r12 with only PHY1 in use (Alastair saw 0 on his board), and 2
on r11 (Alastair's v1 driver). Unbinding EHCI1/OHCI1 drops `usb01-ref` to 0 but leaves `bus-otg`
at 1, so the extra reference is not from this series' PHY1 path. `clk_summary` lists only
`4100400.phy` (`bus`) as consumer. Not traced yet.

## Control (2026-12-14): the failure did not reproduce on this board

Same r12 kernel with a LAB switch `phy_sun4i_usb.lab_siddq_late` (`patches-lab/m7-step2/`) that
restores the old order (SIDDQ cleared after the PHY reset). Interleaved A/B, same device and port.

| Run | v4 order | old order | Log |
|---|---|---|---|
| EHCI1/OHCI1 unbind/rebind, alternating | 200/200 at 480M, 0 errors | 200/200 at 480M, 0 errors | `dados-m7-step2/20261214-ehci1-ab` |
| warm reboots, alternating entries `trixie-pkg` / `trixie-pkg-late` | 58/58 checked boots at 480M on EHCI1, 0 errors | 57/57 | `dados-m7-step2/20261214-014527-reboot-reboot` |

In the reboot run, 4 boots have no record (serial harness, #159) and 1 reboot command was lost on
the serial shell, so the script power-cycled the board (one cold boot, counted in neither column).
`xhci1_hcrst_ms` 0.2 on all checked boots. Conclusion: no failure with either order, so this is a
no-regression report, not evidence that the new order fixes anything on the A7A.

## E-mail (reply to the cover letter)

```
To: Vinicius Pedrosa <vinicius.eduardo.pedrosa@gmail.com>
Cc: Vinod Koul <vkoul@kernel.org>, Rob Herring <robh@kernel.org>,
    Krzysztof Kozlowski <krzk+dt@kernel.org>, Conor Dooley <conor+dt@kernel.org>,
    Neil Armstrong <neil.armstrong@linaro.org>, Manivannan Sadhasivam <mani@kernel.org>,
    Chen-Yu Tsai <wens@kernel.org>, Jernej Skrabec <jernej.skrabec@gmail.com>,
    Samuel Holland <samuel@sholland.org>, Maxime Ripard <mripard@kernel.org>,
    Alastair D'Silva <alastair@d-silva.org>, devicetree@vger.kernel.org,
    linux-phy@lists.infradead.org, linux-arm-kernel@lists.infradead.org,
    linux-sunxi@lists.linux.dev, linux-kernel@vger.kernel.org
In-Reply-To: <20261210112557.36960-1-vinicius.eduardo.pedrosa@gmail.com>
Subject: Re: [PATCH v4 0/3] phy: sun4i-usb: A733 USB PHY binding and OTG bus clock

Hi Vinicius,

I tested this series on a Radxa Cubie A7A (A733), on v7.4-rc6 plus
sunxi/for-next (c9700803) and the pending A733 DT/USB series. The USB
PHY node uses the A733 compatible alone with the three clocks; EHCI1
and OHCI1 are enabled, EHCI0/OHCI0 are not.

With a USB 2.0 flash drive (13fe:1d00) on the EHCI1/OHCI1 port, the
drive enumerated on EHCI1 at 480 Mbps with no enumeration errors and
no fallback to OHCI1 in all of these runs:

- 56 checked boots out of 60 consecutive warm reboots.
- 58 warm reboots, interleaved with 57 warm reboots of the same kernel
  with a local switch that restores the old order (SIDDQ cleared after
  the reset).
- 200 ehci1/ohci1 unbind/rebind cycles, interleaved with 200 using the
  old order.

I could not reproduce the failure on this board with the old order
either, so this only shows that the series causes no regression here.
I did not do cold boots, and PHY0 is not used on this board.

Tested-by: Paulo José Rolim Braga Filho <paulojjj@gmail.com> # Radxa Cubie A7A

Thanks,
Paulo
```
