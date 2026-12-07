# Draft 0002 — AIC8800 firmware licence and mainline plan (Radxa / AIC)

Status: **draft, not sent** (human gate, CLAUDE.md rule 2 and decision 0013). Issue #61.
Channel: GitHub issue on `radxa-pkg/aic8800` (Radxa packages the vendor driver and firmware there;
AIC has no public tracker). Optional copy: Radxa forum, Cubie A7A category.
Before sending: check that no such issue already exists in `radxa-pkg/aic8800` (open and closed),
and re-check the linux-wireless RFC state (links below).

---

**Title:** Firmware redistribution licence for AIC8800 (USB), and any plan for a mainline driver?

Hi,

I'm working on mainline Linux support for the Radxa Cubie A7A (Allwinner A733), whose Wi-Fi is the
AIC8800 on USB (`aic8800_fdrv` with the D80 firmware). We currently build your driver from this
repository (tag `5.0+git20260123.5f7be68d-11`) out of tree and ship it as a prebuilt module package.
Thank you for maintaining it.

Two questions:

1. **Firmware licence.** The files under `src/USB/driver_fw/fw/` have no licence file of their
   own; `debian/copyright` lists all of `src/*` as GPL-2, which would include the firmware binaries,
   but there is no source for them. Could AIC (or Radxa on their behalf) publish an explicit
   redistribution licence for the firmware, ideally one acceptable to
   `linux-firmware` (for example the usual "redistribution in binary form, unmodified" terms)?
   Without it, distributions cannot ship the firmware and no driver can be accepted in mainline.
   The SDIO driver RFC on linux-wireless (July 2026) lists the same missing permission as a blocker.

2. **Mainline driver.** Is AIC or Radxa working on, or planning, a mainline (`drivers/net/wireless`)
   driver for the USB variant? The linux-wireless maintainers asked for a redesign of the vendor
   code rather than a port (netdev, October 2025). If someone starts that work, we can test on the
   Cubie A7A and report results.

References:
- RFC, AIC8800 SDIO FullMAC driver (linux-wireless, July 2026): https://lwn.net/Articles/1084468/
- Review of the earlier v1 (netdev, October 2025): https://lists.openwall.net/netdev/2025/10/21/79

Thanks,
<human's name>
