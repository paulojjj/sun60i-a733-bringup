# References

Collected on 2026-11-29. The researcher maintains this list.

## Community and status

- Armbian forum — "Radxa Cubie A7A/A7Z - Allwinner a733":
  https://forum.armbian.com/topic/56130-radxa-cubie-a7aa7z-allwinner-a733/
- Community mainline image (Nick A), release V0.1 (A7A/A7Z/A7S):
  https://github.com/NickAlilovic/build/releases/tag/Radxa-Cubie-A7A-A7Z-A7S-Mainline-V0.1
- Nick A's edge kernel config:
  https://github.com/NickAlilovic/build/blob/Radxa-mainline-WIP-a7s/config/kernel/linux-sun60iw2-edge.config
- BSP maintained by alexc: https://github.com/alexcaoys/allwinner-bsp
- TF-A fork for A733 (rvdr): https://github.com/rvdr/arm-trusted-firmware/tree/sun60i-a733
- A733 resource list: https://github.com/lilyco-42/awesome-radxa-a733
- Kernel 6.6 with a "gigabit ethernet fix" (reference for values that work in the BSP):
  https://github.com/Rabs9/radxa-cubie-a7a-kernel
- Index of the A7S DTS work: https://github.com/crescenzo77/radxa_cubie_a7s_allwinner_a733

## Kernel series (check the latest version on lore)

- clk: sunxi-ng — A733 CCU and PRCM (Junhui Liu), v6: https://lwn.net/Articles/1099678/
- clk: sun6i-rtc — A733 RTC (Jerome Brunet / Junhui Liu), v6 (Jul 2026)
- dmaengine: sun6i-dma — A733 DMA (Yuanshen Cao), v5 (Aug 2026)
- pinctrl: sunxi — A733 (Andre Przywara), RFC (Aug 2025)
- arm64: dts — A733 + Cubie A7S (Enzo Adriano), v1 (Jun 2026)
- U-Boot: sunxi A733 (Yixun Lan), v3 (Jan 2026)

## Radxa

- A7A downloads: https://docs.radxa.com/en/cubie/a7a/download
- A733 images (includes trixie tests): https://github.com/radxa-build/radxa-a733/releases
- UART debugging: https://docs.radxa.com/en/cubie/a7a/system-config/uart_debug

## Kernel process

- AI Coding Assistants: https://docs.kernel.org/process/coding-assistants.html
- Submitting patches: https://docs.kernel.org/process/submitting-patches.html
- b4: https://b4.docs.kernel.org/
