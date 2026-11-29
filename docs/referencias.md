# Referências

Levantadas em 29/11/2026. O pesquisador mantém esta lista.

## Comunidade e status

- Fórum Armbian — "Radxa Cubie A7A/A7Z - Allwinner a733":
  https://forum.armbian.com/topic/56130-radxa-cubie-a7aa7z-allwinner-a733/
- Imagem mainline da comunidade (Nick A), release V0.1 (A7A/A7Z/A7S):
  https://github.com/NickAlilovic/build/releases/tag/Radxa-Cubie-A7A-A7Z-A7S-Mainline-V0.1
- Config do kernel edge do Nick A:
  https://github.com/NickAlilovic/build/blob/Radxa-mainline-WIP-a7s/config/kernel/linux-sun60iw2-edge.config
- BSP mantido por alexc: https://github.com/alexcaoys/allwinner-bsp
- Fork TF-A para A733 (rvdr): https://github.com/rvdr/arm-trusted-firmware/tree/sun60i-a733
- Lista de recursos da A733: https://github.com/lilyco-42/awesome-radxa-a733
- Kernel 6.6 com "gigabit ethernet fix" (referência de valores que funcionam no BSP):
  https://github.com/Rabs9/radxa-cubie-a7a-kernel
- Índice do trabalho de DTS da A7S: https://github.com/crescenzo77/radxa_cubie_a7s_allwinner_a733

## Séries no kernel (verificar versão mais recente no lore)

- clk: sunxi-ng — A733 CCU e PRCM (Junhui Liu), v6: https://lwn.net/Articles/1099678/
- clk: sun6i-rtc — A733 RTC (Jerome Brunet / Junhui Liu), v6 (jul/2026)
- dmaengine: sun6i-dma — A733 DMA (Yuanshen Cao), v5 (ago/2026)
- pinctrl: sunxi — A733 (Andre Przywara), RFC (ago/2025)
- arm64: dts — A733 + Cubie A7S (Enzo Adriano), v1 (jun/2026)
- U-Boot: sunxi A733 (Yixun Lan), v3 (jan/2026)

## Radxa

- Downloads da A7A: https://docs.radxa.com/en/cubie/a7a/download
- Imagens A733 (inclui testes trixie): https://github.com/radxa-build/radxa-a733/releases
- Debug pela UART: https://docs.radxa.com/en/cubie/a7a/system-config/uart_debug

## Processo do kernel

- AI Coding Assistants: https://docs.kernel.org/process/coding-assistants.html
- Submitting patches: https://docs.kernel.org/process/submitting-patches.html
- b4: https://b4.docs.kernel.org/
