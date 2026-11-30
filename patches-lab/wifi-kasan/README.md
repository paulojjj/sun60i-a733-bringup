# Kernel de diagnóstico do Wi-Fi (decisão 0005, issue #21) — LAB, fora do build padrão

Aplicar sobre a base B **com os patches 0001–0006** (`../wt/work-b/linux` @ `6330b60ee`), na ordem:
séries do Alastair D'Silva (PCIe + Combo PHY; USB 3.0 sem o patch 7/11; USB 2.0 host), já com os
ajustes de contexto, mais o patch LAB do DTS da A7A. Config: `out/config` +
`config/lab-wifi-kasan.config.lab`. Gerados com `git format-patch` do branch `wifi/kasan-usb`.

Estado (30/11/2026 02:25): compila; o driver aic8800 5.0 compila contra ele; **o DWC3 não sobe**
("this is not a DesignWare USB3 DRD Core"), mesmo com o PD_USB2 ligado e os gates MSI-Lite 1/2
no nó. Ver o achado 0008.
