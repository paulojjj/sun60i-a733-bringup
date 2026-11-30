# Kernel de diagnóstico do Wi-Fi (decisão 0005, issue #21) — LAB, fora do build padrão

Aplicar sobre a base B **com os patches 0001–0006** (`../wt/work-b/linux` @ `6330b60ee`), na ordem:
séries do Alastair D'Silva (PCIe + Combo PHY; USB 3.0 sem o patch 7/11; USB 2.0 host), já com os
ajustes de contexto, mais o patch LAB do DTS da A7A. Config: `out/config` +
`config/lab-wifi-kasan.config.lab`. Gerados com `git format-patch` do branch `wifi/kasan-usb`.

Estado (30/11/2026 02:25): compila, mas o DWC3 não subia. **Resolvido às 05h45** (achado 0008):
o USB 3.1 precisa de `USB3P1_BGR = 0x00030010`, do driver do Combo PHY do Armbian 0050 e do
soft reset host-only do BSP. Às 06h10 o Wi-Fi enumera (PM0/PM1, decisão 0007).

**Kernel usado nos testes de memtester/iperf (achado 0008, 30/11 12h–17h):** build `#11`
(`7.4.0-rc1-a733bringup-kasan+`, 30/11 06:55), Image sha256 `a0f171de81225d4f…`
(`../wt/out-wifi-dma32/Image` = `../wt/build-wifi/arch/arm64/boot/Image`). Fonte = branch
`wifi/kasan-usb` @ `8f7ee9cf8` **mais** o diff não versionado `LAB-kernel11-drivers-20261130.diff`
(drivers: DWC3/xHCI/combophy/dma-32bit; arquivos inalterados desde 06:54). O DTS da worktree mudou
depois (DTBs de teste por entrada do extlinux); o estado atual está em `LAB-dts-atual-20261130.diff`.
