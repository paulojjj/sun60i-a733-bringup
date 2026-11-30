# 0008 — Wi-Fi AIC8800D80 (USB) no kernel BSP: o driver congela a placa

Issue #21. Data: 29/11/2026, 23:15–23:42 (UTC-3). Kernel: BSP Radxa `5.15.147-10-a733`.
Driver: DKMS da imagem Radxa (`/lib/modules/5.15.147-10-a733/updates/dkms/aic*_usb.ko.xz`).
Comando: `ENTRY=3 lab/run-seguro.sh wifi-bsp 1500` (script `lab/testes/wifi-bsp.sh`).
Log completo (fora do repo): `logs/20261129-231555-seguro-wifi-bsp/`. Trecho da serial:
`0008-wifi-bsp/serial-teste.txt`.

## Como foi testado

- Entrada 3 "wifi" no extlinux (`lab/prep-wifi-entry.sh`). É a "seguro" sem
  `module_blacklist=aic8800_fdrv,aic_load_fw,aic_btusb`. O `/etc/modprobe.d/lab-sem-aic8800.conf`
  continua bloqueando a carga automática, então só carrega o que o script pede com `insmod`.
- Um módulo de cada vez, com 15 s de espera e o dmesg capturado depois de cada um. O Bluetooth
  (`aic_btusb_usb`) **não** foi carregado.
- Backup da raiz antes do teste: `~/a733-backup/20261129-230038/raiz.tar.gz` (1,8 GB, `gzip -t` ok).

## Resultado

| Etapa | Resultado |
|---|---|
| Chip no USB antes do driver | `a69c:8d80 aicsemi AIC Wlan` (modo carregador) |
| `aic_load_fw_usb` | ok: identifica **AIC8800D80**, envia o firmware de `/lib/firmware/aic8800_fw/USB/aic8800D80/` (`fmacfw_8800d80_u02.bin`, `rd_version_val=06090101`); o chip se reconecta como `a69c:8d81 AICSemi AIC 8800D80`. Os "probe ... failed with error -1" no 8d81 são do próprio carregador, que só atende o 8d80. |
| `aic8800_fdrv_usb` | `insmod` rc=0, `ieee80211 phy0` registrado ("PERMISSIVE CUSTOM REGULATORY RULES") e, a seguir, **congelamento total** em menos de 15 s |
| Scan / conexão / vazão | não chegaram a rodar |

Depois do registro do `phy0` (52,3 s) a serial não mostra **mais nada**: nem oops, nem panic, nem
saída do script. A placa para de responder ao ping, e o `panic=10` não a reinicia, o que indica
travamento sem panic. O journal do boot não chegou ao disco. A placa só voltou com o corte de
energia (`run-seguro.sh`, 23:41). Depois disso, no seguro: nenhum erro de ext4 e o extlinux.conf íntegro.

## Conclusão

- O hardware responde: o chip enumera, recebe o firmware e reinicia no modo Wi-Fi.
- O travamento é do **driver Wi-Fi da Radxa (`aic8800_fdrv`) no próprio kernel do fabricante**. Ele
  se repete sem o Bluetooth e sem a interface gráfica, o que confirma a hipótese do achado 0003.
  Portar esse driver para o mainline do jeito que está não resolve.
- Não se sabe ainda **o que** dentro do fdrv trava: inicialização do rádio, IRQ/URB do USB, ou
  algo que o userspace dispara ao ver o `wlan0` (NetworkManager/udev). Próximos testes possíveis:
  carregar com o NetworkManager parado; parâmetros do módulo (`modinfo`); kernel com
  `softlockup_panic`/`hung_task_panic` e `sysrq` pela serial para tirar um backtrace.

## Armadilha encontrada

O corte de energia logo depois de editar o `/boot/extlinux/extlinux.conf` fez o U-Boot ler a versão
antiga: ele lê o ext4 sem reaplicar o journal. O `run-seguro.sh` agora faz `sync` na placa antes de
cada corte, e o `prep-wifi-entry.sh` também faz `sync` no fim.

## Pesquisa (29/11/2026, 23h50)

- **Versão instalada na placa:** `aic8800-usb-dkms` e `aic8800-firmware` `4.0+git20250410.b99ca8b6-2`
  (abril de 2025; módulo `version 6.4.3.0`). Isso vem da imagem Radxa.
- **Versão mais nova da Radxa:** `5.0+git20260123.5f7be68d-11`, publicada em 09/11/2026
  (https://github.com/radxa-pkg/aic8800/releases). Commits relevantes desde a instalada:
  "fix: avoid usb reboot hang after suspend" (PR #95, jul/2026); "usb: fix set_monitor_channel
  guard for 6.12.101+"; "fixing building on kernel 7.4" (e31c031, nov/2026). Nenhum fala de
  congelamento ao carregar o fdrv. O PR #113 (rascunho) recupera firmware USB que para de
  responder, mas só para as variantes DC/DW.
- **Mainline:** não há driver AIC8800 USB no kernel. O único esforço conhecido é um RFC de driver
  **SDIO** na linux-wireless (jul/2026), sem merge. Drivers da comunidade para o D80 USB:
  shenmintao/aic8800d80 e forks (por exemplo Xanderful/aic8800d80, para kernel 6.15+).
- O fórum do Armbian (tópico da Cubie A7A) bloqueia acesso automático (HTTP 403) e não foi lido.
- **Próximo teste:** instalar a versão `5.0+git20260123-11` (script `lab/instala-aic8800.sh`) e
  repetir o `wifi-bsp`. Como ela já compila no 7.4, também serve de ponto de partida para o mainline.

## Driver 5.0+git20260123-11 (30/11/2026, 00:05–00:22)

Instalado com `lab/instala-aic8800.sh` (DKMS na placa; `srcversion` AAA9AA416FE052C8DC1FFA7, antes
CB3B06D69242056CD68DC72). Quatro rodadas de `ENTRY=3 lab/run-seguro.sh wifi-bsp`:

| Rodada (log) | NetworkManager | Até onde foi | Fim |
|---|---|---|---|
| 000547 | ligado | wlan0, scan (24 redes), conexão em 5,7 GHz HE 80 MHz (rx 360 / tx 144 Mbit/s, −57 dBm), **download 94 Mbit/s** | parada durante o iperf; o vigia acusou travamento, mas a rota para a VM pela wlan0 quebrava o ping (pode ter sido falso positivo) |
| 001059 | ligado | wlan0, scan | conexão FAIL: corrida com o perfil salvo do NM (corrigido); **sem travar** |
| 001403 | ligado | `phy0` registrado | **congelou ~1 s depois do insmod**, sem oops (batimento parado) |
| 001743 | **parado** | wlan0, scan, início da conexão (wpa_supplicant) | **oops + panic aos 76 s** (`0008-wifi-bsp/oops-v5-sem-nm.txt`) |

O driver novo **funciona** quando não trava, mas o travamento continua, de forma intermitente. Parar
o NetworkManager não resolve.

### O oops (rodada 001743)

- CPU 3 em idle, IPI de broadcast do timer: `ipi_handler → tick_receive_broadcast →` chamada para
  `pc = 0xfffa800008105f00`, "address between user and kernel address ranges", IABT.
- O endereço válido seria `0xffff800008105f00` (uma função do kernel). Diferença: o byte 6 passou de
  `ff` para `fa`, ou seja, **dois bits zerados** (bits 48 e 50) num ponteiro de função
  (`clock_event_device->event_handler`). É corrupção de memória, longe do driver, como as panics do
  M0 (achado 0003) no caminho do mmc.
- Hipóteses ainda abertas: (a) o driver escreve fora do que é dele (por exemplo limpa bits de flag
  num endereço já liberado); (b) instabilidade elétrica quando o rádio opera. O padrão "bits
  zerados" é compatível com (a), mas isso não prova nada.
- O kernel BSP tem `CONFIG_KASAN_HW_TAGS=y`, que precisa de MTE, e os Cortex-A76/A55 do A733 não
  têm MTE. Não há KFENCE nem SLUB_DEBUG. Ele **não serve** para achar quem corrompe. Um kernel
  mainline compilado por nós com `KASAN_GENERIC` serviria, depois do USB (série do Alastair) e do
  driver 5.0, que já compila no 7.4.

### Ferramentas novas
- Batimento na serial a cada 20 s durante os testes (`run.sh`, `run-seguro.sh`). O vigia só acusa
  travamento se nem o batimento aparecer.
- `wifi-bsp.sh`: `WIFI_SEM_NM=1` (para o NetworkManager), `WIFI_PARAMS` (parâmetros do fdrv),
  `WIFI_MODO=ocioso` (driver carregado, rádio parado). Remove o perfil salvo do NM no início e no
  fim, para não deixar a senha na placa.

## Isolando o gatilho (30/11/2026, 00:22–00:52; driver 5.0, NetworkManager parado)

| Modo (`WIFI_MODO`) | O que o rádio faz | Resultado (log) |
|---|---|---|
| `ocioso` | driver carregado, `wlan0` DOWN | **estável 600 s** (002214) |
| `up` | `wlan0` UP, sem scan nem conexão | **estável 600 s** (003451) |
| `scan` | `iw scan` a cada 10 s | **reset espontâneo** entre 113 e 133 s (004709) |
| (completo, rodada 001743) | scan + início da conexão | oops por ponteiro corrompido aos 76 s |

- Com o rádio parado ou só ligado, nada acontece em 10 min. **O problema começa quando o rádio
  opera** (scan, conexão, tráfego). É uma rodada por modo, então serve de indício, não de estatística.
- O reset da rodada `scan` foi **sem nenhuma mensagem do kernel**: o último batimento é de 113,7 s e
  em seguida vem `HELLO! BOOT0 is starting!`. Não foi panic, que apareceria na serial com
  `loglevel=4`. Foi um reset de hardware: watchdog do SoC ou PMIC. O motivo não fica registrado no
  dmesg do BSP. O systemd não usa o watchdog (`RuntimeWatchdogSec` comentado), e não foi possível
  ver se `/dev/watchdog0` estava armado.
- No reset a quente, o BOOT0 não conseguiu iniciar o cartão ("Card did not respond to voltage
  select", "Loading boot-pkg fail"). Isso é compatível com um cartão que continua em 1,8 V UHS
  porque não foi desligado. O vigia religou pela tomada e tudo voltou ao normal.
- Quadro geral: corrupção de memória (oops com 2 bits zerados), congelamentos sem mensagem e um reset
  de hardware, todos **só com o rádio em operação**. As duas hipóteses continuam: (a) bug do driver
  no caminho de RX/TX (escrita fora do buffer, DMA) e (b) problema elétrico quando o rádio opera. A
  linha dcdc1 de 3,3 V alimenta "vcc-wifi-hub-pci-gpio-led" (tabela do achado 0006). O reset de
  hardware pesa um pouco a favor de (b), mas nada aqui separa as duas.

## Próximos passos possíveis

1. **Software:** kernel mainline nosso com `KASAN_GENERIC`, mais a série USB do Alastair e o driver
   5.0 (que compila no 7.4). O KASAN mostra quem escreve fora. Gate: portar ou compilar o driver
   fora da árvore.
2. **Elétrico:** medir a dcdc1 (3,3 V Wi-Fi/hub) com osciloscópio durante o scan, e ler os
   registradores de motivo de desligamento/reset do AXP318W (pedem datasheet; nada de inventar
   endereço). Mexer em tensão é gate.
3. Relatar no radxa-pkg/aic8800 com o oops (público, então é gate e fica como rascunho).

## Mainline com KASAN (decisão 0005; 30/11/2026, 01:10–02:25)

- Kernel `7.4.0-rc1-a733bringup-kasan+` (worktree `../wt/wifi-k`, patches em
  `patches-lab/wifi-kasan/`). O driver aic8800 5.0 **compila de primeira** contra ele, fora da
  árvore. A Image tem 81 MB (KASAN) e o U-Boot a carrega sem problema.
- **O USB não sobe:** `dwc3-generic-plat 6a00000.usb: this is not a DesignWare USB3 DRD Core` e
  `-ENODEV`. O DWC3 lê errado o próprio registrador de ID.
- O diagnóstico só de leitura (`lab/testes/usb-diag.sh`, log `*-seguro-usb-diag`) mostrou:
  - genpd **USB2 on** e PCIE on;
  - os gates `bus-msi-lite0/1/2` **desligados**. No BSP, msi-lite1/2 ficam ligados com consumidores.
- Pôr `CLK_BUS_MSI_LITE1/2` nos clocks do DWC3 **não resolveu** (2ª rodada, mesmo erro).
- O clock do PCK-600 confere: o BSP usa `r-ppu`, que é o `bus-r-ppu` do mainline.
- Diferença que sobra em relação à placa onde o Alastair validou (OrangePi 4 Pro): lá o
  **combophy0 fica habilitado em modo USB 3** (patch 7/11, que não aplica sobre a série de PCIe
  que temos), com um regulador SerDes de 1,8 V. Hipótese: o DWC3 do A733 depende do SerDes ou do
  Combo PHY para responder. Não confirmado.
- Busca pela árvore do Alastair (30/11, 02:40): **não encontrada**. O patch 7/11 espera
  `phy-sun60i-combophy.c` no blob `ed7a0d432ae2`, mas a série de PCIe publicada traz outro, ou
  seja, ele usou uma revisão não publicada. O repositório jonas5/orangepi-4pro-armbian usa outra
  implementação (derivada do BSP, 7.1.5) e não dá para combinar.
- Teste da dependência do SerDes (30/11, 02:50): clocks `SERDES_PHY/AHB_SERDES/MBUS_SERDES/
  HOSC_SERDES0` e reset `RST_BUS_SERDES` no nó do DWC3, ligados antes da verificação do ID
  (`dwc3_core_probe`: deassert → clocks → `dwc3_core_is_valid`). **O mesmo erro.** Fica
  descartado que o problema seja só falta de clock/reset do SerDes. A mudança foi desfeita.
- Suspeita que sobra: o pré-requisito **"A733 PCK-600 power domain fix"** do Alastair, que não foi
  publicado (só aparece como prerequisite-patch-id). O genpd mostra USB2 "on" (estado de
  software), mas o domínio pode não estar ligado de fato no hardware.

## Comparação com o BSP (30/11/2026, 03:00–03:30)

Fontes: `radxa/allwinner-bsp` (`drivers/pm_domain/pck600_domains.c`, `drivers/usb/dwc3/dwc3-sunxi-plat.c`,
`phy-sunxi-plat.c`, `drivers/clk/sunxi-ng/ccu-sun60iw2.c`, `include/dt-bindings/{clock,reset}/sun60iw2-ccu.h`)
e NetBSD `sys/arch/arm/sunxi/sun60i_a733_ppu.c`.

| Item | BSP | Mainline (nosso) | Igual? |
|---|---|---|---|
| PCK-600: ligar o domínio | escreve 0x8 em `id<<12 + 0x0`, espera em `+0x8` | idem; erro seria registrado e não houve | sim (NetBSD também) |
| Clock do PCK-600 | `r-ppu` | `CLK_BUS_R_PPU` | sim |
| Clocks do nó `snps,dwc3` | `USB2_MF` (bus), `USB2_U2_REF` (ref), `USB2_SUSPEND` | os 3 e mais: bus-usb2, ahb-usb-sys, u3-utmi, u2-pipe, usb2-sys, msi-lite1/2, usb01-ref (teste) | sim (superconjunto) |
| Reset do DWC3 | `RST_USB_2` = `0x135c` bit 16 | `RST_BUS_USB2` = `0x135c` bit 16 | sim |
| Glue (`dwc3-sunxi-plat`) antes do core | libera resets, liga clocks, cria o filho; nenhum registrador | generic-plat faz o mesmo | sim |
| Probe do PHY USB2 | não escreve registradores (só no init) | idem | sim |

Testes que **não** mudaram o erro "not a DesignWare USB3 DRD Core":
- gates msi-lite1/2;
- clocks e reset do SerDes;
- `usb2-u2-ref` + `usb01-ref`;
- resets do MSI-Lite 1/2. Este teste derrubou o cartão SD quando o DWC3 reafirmou os resets na
  falha: esses resets já estavam liberados, e o MSI-Lite é compartilhado com o mmc.

**Conclusão:** a diferença não está em clock, reset nem domínio de energia descritos no DT. Ou é
uma escrita que o BSP (ou o firmware ou o U-Boot do BSP) faz em outro lugar, ou o Alastair tem uma
peça não publicada (o "PCK-600 fix" ou a revisão de PCIe/Combo PHY). O caminho mais curto é
perguntar a ele.

## Causa raiz do "not a DesignWare" (30/11/2026, 02:55–03:35)

Método: leitura só de registradores (`/dev/mem`, `lab/testes/usb-regs.sh`) no BSP com o USB
funcionando, e prints de diagnóstico LAB no `dwc3_core_is_valid` do mainline (diff em
`patches-lab/wifi-kasan/LAB-diag-usb3p1-20261130.diff`). Kernel testado: `7.4.0-rc1-a733bringup-kasan+`
(worktree `../wt/wifi-k`, branch `wifi/kasan-usb` + o diff), sempre por `ENTRY=2 lab/run-seguro.sh usb-diag`.

1. **No mainline o DWC3 lê tudo zero** (GSNPSID, GUID, GCTL), mesmo 210 ms depois, com o PD_USB2
   ligado de fato no hardware (PWPR=PWSR=8) e o reset liberado. No BSP: GSNPSID = `0x33313130`
   (DWC_usb31). Evidência: `0008-wifi-bsp/usb-regs-bsp.txt`, `usb-diag-passos-ccu.txt`.
2. **O CCU não é a causa.** No probe, os registradores de USB do CCU estão iguais aos do BSP. Ligar,
   um por vez, tudo o que o BSP tem a mais (`0x5c0` b31/b29, `0x5e0`, resets e gates de USB PHY0/1,
   OTG, EHCI1/OHCI1) não muda nada (`usb-diag-passos-ccu.txt`). Ao contrário do que o mainline
   supõe, `0x135c` bit0 (`bus-usb2`) não é gravável e fica 0 no BSP. Usar só os clocks do BSP no nó
   também não resolveu (run 030155).
3. **Causa: o gate do controlador USB 3.1 fica no bloco subsys do SerDes, fora do CCU.** O registrador
   é `SUBSYS_USB3P1_BGR` = `0x6c00008`, com `USB3P1_HCLK_EN` BIT(16), `USB3P1_ACLK_EN` BIT(17) e
   `USB3P1_USB2P0_PHY_RSTN` BIT(4). A fonte é o BSP `drivers/phy/sunxi-cadence-combophy.c`
   (`combo_usb_clk_set()`, chamado no probe do SerDes). No BSP ele vale `0x00030010`; no mainline,
   `0x00000000`. O Combo PHY mainline que temos só trata o `PCIE_BGR` (+0x4). Gravando `0x00030010`
   antes da leitura do ID, **o GSNPSID passa a ler `0x33313130`**, igual ao BSP
   (`usb-diag-usb3p1-bgr.txt`). Isso explica por que funcionava para o Alastair: o patch 7/11 dele
   (modo USB3 do Combo PHY) deve ligar esse gate.
4. **Próximo bloqueio: clocks do lado USB3.**
   - O `DCTL.CSFTRST` do mainline não limpa ("DWC3 controller soft reset failed").
   - O BSP 5.15 nem usa o CSFTRST em host-only: só pulsa o PHYSOFTRST dos PHYs. Imitando o BSP
     (LAB), o núcleo sobe e registra o xHCI, mas o **xHCI dá timeout no setup** (`can't setup: -110`,
     `usb-diag-xhci-timeout.txt`).
   - Não resolveram: `USB3P1_ONLY_UTMI_CLK_SEL` (b21), b21+b20 e tirar `snps,dis_u3_susphy_quirk`.
   - Hipótese: sem o Combo PHY em modo USB3, que gera o pipe clock, o xHCI não sai do reset. O
     BSP liga também o regulador `serdes1v8-supply` (gate humano).

**Contribuição upstream possível:** o DWC3 do A733 depende do `USB3P1_BGR` do SerDes, que nenhum
driver publicado liga (a série de PCIe só trata o `PCIE_BGR`). Isso deve ir para o Alastair ou para a
revisão da série. Enviar e-mail é gate.

## USB funcionando no mainline (30/11/2026, 05:30–05:42; opções "c" e "a" aprovadas pelo humano)

- **(c) Onde o xHCI travava:** no HCRST. O `USBCMD` fica em `0x2` e o reset nunca completa
  (`usb-diag-xhci-hcrst.txt`). Faltava clock no bloco.
- **(a) Combo PHY em modo USB3:**
  - Driver: `sunxi-cadence-combophy.c` + `combo0_calib_array.h`, do patch 0050 do Armbian PR
    10712 (Alastair D'Silva, derivado do BSP), compilado como `CONFIG_PHY_SUNXI_CADENCE_COMBOPHY_LAB=y`.
  - DT: nó `serdes@6c00000` como no DTS do Armbian (0054), com os clocks dcxo-serdes do RTC
    e `serdes1v8-supply = <&reg_cldo5>` (1800 mV fixo, igual ao BSP). O syscon mainline foi
    desligado. DWC3 com `phys = <&u2phy>, <&combo0_usb>`.
  - Diff LAB do kernel: `patches-lab/wifi-kasan/LAB-diag-usb3p1-20261130.diff`. Os dois arquivos
    novos vêm do 0050 e não estão no diff.
  - O PHY sobe (1192 registros "golden" aplicados, PMA pronto) e o cldo5 fica em 1800 mV, mas o
    HCRST continua travando (`usb-diag-combophy-armbian.txt`). O driver do Armbian grava
    `USB3P1_BGR = 0x00330033`.
- **Com `USB3P1_BGR = 0x00030010`, o valor exato do BSP, gravado antes do soft reset, o USB
  funciona:**
  - o HCRST completa em ~200 ms;
  - o xHCI registra os barramentos USB 2.0 e USB 3.x (hci 0x120, mesmos `hcc params` do BSP);
  - o hub da placa é enumerado: `1-1 1a40:0101 USB 2.0 Hub speed=480` (`usb-diag-xhci-ok.txt`).
  - Algum dos bits 0/1/5/20/21 que o driver do Armbian liga atrapalha. Sem o PHY USB3, os bits
    20/21 sozinhos não bastavam.
- Continuam LAB (só o soft reset do BSP em host-only e o valor do `USB3P1_BGR`) e precisam virar
  patches de verdade.
- **O chip Wi-Fi (a69c:8d80) ainda não aparece atrás do hub.** No BSP, ele é alimentado por dois
  `regulator-fixed` sempre ligados, com GPIOs do R-PIO (`pinctrl@7025000`, banco 1):
  - `wifi_power_en` em PM0;
  - `wifi_chip_en` em PM1.

  O DTS mainline da A7A não tem nenhum dos dois. Adicioná-los é regulador no DT: gate humano.

### Confirmação dos pinos de energia do Wi-Fi (30/11/2026, 05:55, só leitura)
`lab/testes/gpio-wifi.sh` (`/sys/kernel/debug/gpio`, pinmux e reguladores) nos dois kernels:
- **BSP:** `gpio-384 (PM0) wifi_power_en out hi` e `gpio-385 (PM1) wifi_chip_en out hi`, ambos 3300 mV,
  sem outro dono. Também estão em saída alta `PL2 usb0-vbus` e `PM5 usb1-vbus`.
  Evidência: `0008-wifi-bsp/gpio-wifi-5.15.1.txt`.
- **Mainline:** nenhum desses pinos é requisitado, então ficam no estado de reset. Nenhum nó do DT
  usa PM0/PM1. Evidência: `0008-wifi-bsp/gpio-wifi-7.4.0.txt`.

### Confirmação pelo esquema da Radxa (30/11/2026)
Fonte: `radxa_cubie_a7a_v1.10_schematic.pdf`
(https://dl.radxa.com/cubie/a7a/docs/hw/radxa_cubie_a7a_v1.10_schematic.pdf, rev. V1.10 de 28/04/2025;
falta confirmar se a nossa placa é dessa revisão).

- **Pág. 7 (SoC):** `PM0` → net `USB_WIFI_PWR`; `PM1` → net `WL-REG-ON`.
- **Pág. 13 (WIFI/BT):**
  - Módulo **FCU760K** (U3, que contém o AIC8800D80). O USB dele vai em `USB4_DP/DM`, a porta 4 do
    hub, o que confirma o `1-1.4` visto no BSP.
  - `WL-REG-ON` → R20 0 Ω → `WL-REG-EN` = pino 17 **CHIP_EN** do módulo.
  - `USB_WIFI_PWR` → R41 10 kΩ → base de Q9 (NPN MMBT3904). Q9 puxa o gate de Q8 (P-MOS WPM2015,
    com R33 de 10 kΩ de pull-up para `VCC-WIFI`) e Q8 chaveia `VCC-WIFI` → `WIFI_3V3` (VBAT do módulo).
    **Nível alto liga a alimentação.** Com o pino em entrada, como no mainline, Q9 fica cortado e o
    módulo fica sem energia.
- Isso confirma a polaridade do BSP (`enable-active-high`, saída alta) e explica por que o Wi-Fi não
  aparece no mainline.

### Wi-Fi energizado no mainline (30/11/2026, 06:07)
- O humano confirmou pela foto a revisão da placa: a serigrafia diz **"Cubie A7A V1.10"**, a mesma do
  esquema. Ele também autorizou o gate de regulador.
- No DTS LAB entraram dois `regulator-fixed`, always-on e ativos em nível alto:
  - `wifi-power-en` em PM0 (`<&r_pio 1 0>`);
  - `wifi-chip-en` em PM1 (`<&r_pio 1 1>`);
  - entrada pelo dcdc1 de 3,3 V, com 1 ms de partida, como no BSP.
- Resultado: `usb 1-1.4: New USB device found, idVendor=a69c, idProduct=8d80`, "AIC Wlan", 480 Mbit/s
  (`0008-wifi-bsp/usb-diag-wifi-energizado.txt`). O kernel de teste agora tem USB e Wi-Fi visíveis,
  prontos para o driver aic8800 5.0 com KASAN (decisão 0005).

### Mapa do USB da placa pelo esquema (30/11/2026, só leitura)
Pergunta do humano: o Wi-Fi fica limitado a 480 Mb/s mesmo estando numa controladora USB3?
Fonte: o mesmo esquema V1.10. Págs. 3 (BLOCK), 6 (A733 Analog&High-speed) e 14 (USB20_USB30).

- **Controladora USB 3.1 (DWC3, `phys = <&u2phy>, <&combo0_usb>`):**
  - **Par SuperSpeed:** sai pelos pinos `COMB0-TX0/TX1` do SoC (pág. 6), nets `USB_SSTX0P/N` e
    `USB_SSRX0P/N`. Vai **só** para a porta de **baixo** do conector empilhado `CON1`
    (`USB3_TYPE_A_BOTTOM`, pinos RX/TX, pág. 14). Mais nada usa o caminho USB3.
  - **Par High-Speed** (`USB2-DP/DM`): vai ao **hub FE1.1s** (U6, pág. 14; `1a40:0101` no log). Portas
    do hub:
    - porta 1: porta de **cima** do `CON1` (`USB1_DM/DP`);
    - portas 2 e 3: conector duplo `J4` (`USB2_*`, `USB3_*`);
    - porta 4: módulo Wi-Fi/BT FCU760K (`USB4_DP/DM`, pág. 13; o `1-1.4` do log).
- **Porta de baixo do `CON1`:** os fios USB 2.0 dela (`USB1-DM/DP`, pág. 6) vêm da porta USB1 do SoC
  (EHCI/OHCI), e não do DWC3. Então:
  - um aparelho USB3 plugado ali usa o DWC3, pelo par SuperSpeed;
  - um aparelho USB 2.0 plugado ali usa a EHCI e não passa pelo hub.
  O diagrama de blocos (pág. 3) bate com isso: "USB1(HOST)/USB0(OTG)" junto do combo "PCIe3.0&USB3.1"
  vai para a porta "USB3.0", e "USB2" vai para o "USB HUB", que alimenta as portas USB 2.0 e o
  "WIFI&BT" (`USB_HUB4`).
- **O outro combo** (`PCIE1-*/USB2-U3-*`, COMB1, pág. 6) vai para o PCIe (pág. 16, NVMe).
- **Consequência para o Wi-Fi:** o teto de **480 Mb/s** vem do desenho da placa, e o software não muda
  isso. A banda é **dividida** entre o Wi-Fi e as 3 portas USB 2.0 do hub. Isso explica o log
  `usb-diag-wifi-energizado.txt`: `usb2` (10000 Mb/s) aparece vazio porque não havia nada na porta de
  baixo, e o Wi-Fi aparece em `1-1.4` a 480.
- Falta confirmar na placa: o campo `bcdUSB` do Wi-Fi (`lsusb -v -d a69c:8d80`) e um pendrive USB3 na
  porta de baixo enumerando em SuperSpeed (papel Lab).

## Corrupção de memória × quantidade de RAM (mainline KASAN, 30/11/2026, 06:14–08:10)

Kernel `7.4.0-rc1-a733bringup-kasan+` (#10; #11 = #10 + hack de DMA 32 bits), driver aic8800 5.0
compilado fora da árvore contra `../wt/build-wifi` (o `fdrv` precisa de
`KBUILD_EXTRA_SYMBOLS=<aic_load_fw>/Module.symvers`) e instalado em `updates/` pelo `deploy.sh`.
O udev carrega o driver sozinho no boot. As entradas `teste-mem3g`, `teste-mem1g` e `teste-mem2g`
(4, 5 e 6) foram criadas com `lab/prep-mem-entry.sh`. A RAM começa em 0x4000_0000.

| Log (`logs/…-seguro-wifi-bsp`) | RAM | DMA do USB | Teste | Resultado |
|---|---|---|---|---|
| 20261130-061408 | 8 GB | 64 bits | scan | ❌ oops aos ~16 s (stack depot, `folio_batch_move_lru`), travou |
| 20261130-062606 | 3 GB | 64 bits | scan | parou cedo (bug do script); 0 oops em ~45 s |
| 20261130-063710 | 3 GB | 64 bits | scan 300 s | ✅ 26 scans, 0 oops |
| 20261130-065401 | 3 GB | 64 bits | completo | ❌ oops no `udevadm` (kernfs/strcmp) **antes** do driver ("Not tainted"); boot não chegou ao login |
| (sem DHCP) | 1 GB | 64 bits | completo | associou (WPA, 5,7 GHz HE80); sem cliente DHCP fora do NM; 0 oops |
| 20261130-071935 | 1 GB | 64 bits | completo + NM | ✅ conexão, download 24 Mbit/s, 300 s de carga, 0 oops |
| 20261130-073154 | 2 GB | 64 bits | completo + NM | ✅ conexão, download 77 Mbit/s, 300 s de carga, 0 oops |
| 20261130-074415 | 8 GB | **32 bits** (`lab,dma-32bit`) | completo + NM | ❌ KASAN aos 39 s |

- iperf deu 0 em todas: o servidor iperf3 da VM (10.1.50.102) não respondeu pela rede do Wi-Fi
  (10.1.91.0/24). Não investigado.
- **Relatório do KASAN com 8 GB e DMA 32 bits:** `use-after-free in rb_find_bss` (cfg80211), lido
  pela thread `aicwf_msg_busrx` em `rwnx_rx_scanu_result_ind` → `cfg80211_inform_bss_data`. O
  relatório **não fecha**: a página é slab, mas a shadow de toda a vizinhança está em `ff` (página
  livre) e a pilha de "Allocated by" veio vazia. O mais provável é corrupção da memória (ou da
  shadow), não um uso-depois-de-liberar clássico. O objeto estava em phys 0x1_00E6_5268.
- **O que isso descarta:** (1) bit 31 (a sugestão do humano): com 2 GB a RAM vai até 0xBFFF_FFFF e
  passou; (2) só DMA do USB acima de 4 GB: limitar o DWC3/xHCI a 32 bits (dwc3 core +
  `XHCI_NO_64BIT_SUPPORT`, diff em `patches-lab/wifi-kasan/LAB-dma32-20261130.diff`) não resolveu.
- **O que sobra:** a falha depende de **quanta RAM** o kernel usa (≤2 GB passa, ≥3 GB falha) e
  não da máscara de DMA do USB. Hipóteses: (a) DRAM instável na parte alta (outro rank/chip),
  piorando com a carga elétrica do rádio (combina com o reset de hardware visto no BSP); (b) outro
  mestre de DMA ou a própria região alta mal configurada pelo boot0/U-Boot. Uma rodada por
  configuração: falta repetir.
- Próximo teste sugerido: `memtest=` no boot (CONFIG_MEMTEST) com 8 GB, sem Wi-Fi, e o
  `memtester` com o rádio ativo × parado; e repetir 2 GB e 3 GB para ter estatística.

## DRAM, BSP com 2 GB e TX da serial (30/11/2026, 09:40–11:45)

- **memtester no BSP com 8 GB, sem Wi-Fi** (`lab/testes/memtester.sh`, 8 processos × 899 MB):
  - `logs/20261130-110538-seguro-memtester`: testes rápidos (máscara `0x180FF`), 3 voltas,
    **PASS**, 0 falhas;
  - antes disso, 28 min só dos testes lentos 8–14 (máscara `0x7F00`, que por engano selecionou
    esses), 0 falhas na serial. No memtester 4.5 o `MEMTESTER_TEST_MASK` lista os testes que
    **rodam**.
  - Conclusão: a DRAM está boa com o rádio parado.
- **BSP com `mem=2G`** (entrada 7 `wifi-mem2g`): `logs/20261130-112544-seguro-wifi-bsp`, oops no
  escalonador (`rt_mutex_setprio`, panic) aos 32 s, logo depois do `insmod aic8800_fdrv`. O
  `mem=2G` foi confirmado (`logs/*-seguro-meminfo`: `40000000-bfffffff : System RAM`, 1966 MB).
  **A regra "≤2 GB fica estável" não vale para o BSP**; os acertos do mainline com 1 e 2 GB (uma
  rodada cada) podem ter sido acaso.
- **Mainline com 8 GB e TX da serial em break (0 V)** durante todo o teste
  (`lab/run-sem-tx.sh` + `console.py escuta`; o teste roda por SSH e o RX grava a serial):
  `logs/20261130-113808-semtx-wifi-bsp`, KASAN `slab-out-of-bounds in fpsimd_save_user_state` (NetworkManager)
  aos 39 s, depois panic. **O TX em 3,3 V no trilho não é a causa.** O GND continua compartilhado.
  Os `.ko` do aic no mainline ficam em `/root/a733-testes/ko-<versão>`, fora do autoload.
- **Ponto comum de todas as falhas:** começam segundos depois de o `aic8800_fdrv` subir e o rádio
  passar a receber (scan do NM), em qualquer kernel, com qualquer quantidade de RAM no BSP e com o
  TX em 0 V. O KASAN nunca pega o autor da escrita, o que é típico de escrita por DMA (o KASAN não
  vê DMA) ou de falha elétrica.
- Conferido no fonte do driver 5.0 (`aicwf_usb.c`): as URBs de RX usam o mesmo tamanho do skb
  alocado (2048 ou 20480 com agregação), então não há estouro óbvio na recepção. O DT do A733 não
  marca nada como `dma-coherent`.
- **Hipóteses que sobram:** (a) bug no firmware/driver que faz o chip mandar mais dados do que o
  combinado, ou no controlador USB do A733 com o hub FE1.1s; (b) queda de tensão na alimentação
  geral (fonte de 5 V ou dcdc1) quando o rádio transmite.
- **Testes que dependem de acesso físico:** outra fonte de alimentação; medir 5 V e 3,3 V
  (dcdc1) durante o scan; um adaptador Wi-Fi USB de outro fabricante na porta de cima (`CON1`,
  mesmo hub) para ver se a corrupção acompanha o aic8800 ou o caminho USB.

## usbmon durante a falha (30/11/2026, 11:44; `logs/20261130-114430-semtx-wifi-bsp`)

`ENTRY=2 USBMON=1 lab/run-sem-tx.sh wifi-bsp` (mainline 8 GB; a captura do barramento 1 vai por
SSH para `usbmon.txt` na VM, 2663 linhas, e sobreviveu ao panic). O KASAN acusou
`slab-use-after-free in __mutex_lock` e houve vários "Unable to handle", logo depois do `fdrv`.

- **Dispositivo 8d81 (o do driver):** 0 transferências com erro. Mensagens (EP2 IN, URB de
  2048 bytes): todas com status 0, maior recebida = **556 bytes**. Dados (EP1 IN, 20 URBs de
  20480): **nenhuma completou** até a falha, então não havia tráfego de dados.
- Os únicos erros são 20 × `-71` (EPROTO) no EP2 IN do dispositivo 8d80, na desconexão para
  reenumerar como 8d81. Isso é esperado.
- **Conclusão:** o USB entregou só mensagens pequenas e corretas. Não há estouro de buffer por DMA
  nem erro de transferência. A corrupção vem do **software** que processa essas mensagens (driver
  `aic8800_fdrv`), num padrão que o KASAN não pega: escrita por ponteiro velho num objeto já
  **liberado e realocado** para outro dono (o KASAN só vê enquanto o objeto está na quarentena).
  As vítimas variam a cada rodada (stack depot, `task_struct`, folio, `cfg80211_bss`, mutex).
- Bug lateral achado no `aic_load_fw` (`aicwf_txq_prealloc.c`): `aicwf_prealloc_txq_free()` não
  zera `prealloced`, então um segundo carregamento do `fdrv` recebe `NULL`. Não é a causa aqui.
- Próximo: auditar o caminho de mensagens do `fdrv` (`usb_msg_busrx_thread` →
  `aicwf_process_msg_rxframes` → `rwnx_rx_handle_msg` → `cmd_mgr_msgind`), sobretudo quem libera
  skb e `rwnx_cmd`, e testar com a quarentena do KASAN maior (`kasan.quarantine_size`? não existe
  no GENERIC; alternativa: `slub_debug=FZP` com poison, que pega escrita em objeto livre na
  realocação).

## Bits que caem de 1 para 0 (30/11/2026, 12:12; `logs/20261130-121155-semtx-wifi-bsp`)

Mainline 8 GB com `slub_debug=FZPU` (entrada 8 `teste-slubdebug`, criada com
`lab/prep-mem-entry.sh slub_debug=FZPU`). Desta vez o scan chegou a listar 33 redes, mas:

- antes do panic, um WARNING de `list_del corruption` na lista de páginas livres, liberando um
  skb no `aicwf_process_msg_rxframes`:
  `prev->next should be fffffdffc3354a08, but was fffffdffc3314a08`.
  Os dois valores diferem em **um único bit** (bit 18, de 1 para 0);
- depois, panic no stack depot (`find_stack`) com o endereço `fffb0000e2427cd0`, que é um ponteiro
  do mapa linear (`ffff0000…`) com o **bit 50 de 1 para 0**.

Revendo as rodadas anteriores com o mesmo olhar:
- `fffe0000c940d260` e `fffe0000c0003048` (rodadas de 8 GB): `ffff0000…` com o **bit 48 de 1 para 0**;
- no BSP, o oops com "ponteiro de função com 2 bits zerados" (seção do driver 5.0, acima).

Um bug de software (uso depois de liberar, estouro) escreve valores inteiros, não apaga bits
isolados. **Bits que caem de 1 para 0 só com o rádio operando** apontam para erro de hardware na
memória: DRAM perdendo carga, alimentação (VDD2L/eldo1 a 1,075 V pelo boot0, dcdc1, fonte de 5 V)
ou interferência do rádio. Isso explica o KASAN nunca achar o autor, o memtester passar com o
rádio parado, a falha nos dois kernels e o reset de hardware visto no BSP.
Próximo: memtester **com o rádio fazendo scans** (`lab/testes/wifi-memtester.sh`) × sem rádio, na
mesma entrada.

## Prova: a DRAM perde bits nas linhas DQ16/DQ18 com o rádio ativo (30/11/2026, 12:15–12:25)

Mesma entrada (6, mainline `mem=2G`), mesmo kernel e o mesmo memtester (4 × 169 MB, 3 voltas,
testes rápidos `0x180FF`). Nos dois casos o aic8800 fica fora do autoload.

| Log | Rádio | Falhas do memtester | Bits trocados (XOR) |
|---|---|---|---|
| `20261130-121459-semtx-wifi-memtester` | scans contínuos (`lab/testes/wifi-memtester.sh`) | **48** (+0 oops) | 33 × bit 18, 12 × bit 16, 1 × 16+18; 2 × "bad address line" |
| `20261130-121955-semtx-memtester` | desligado (driver não carregado) | **0** | — |

- Nas palavras de 64 bits, as falhas caem **só nos bits 16 e 18**. As corrupções do kernel caíram
  nos bits 18, 48 e 50. Em transferências de 32 bits, os bits 48/50 passam pelas mesmas linhas que
  os 16/18. Então são **duas linhas de dados da DRAM, DQ16 e DQ18 (byte 2), que perdem bits quando
  o rádio opera**.
  - Isso é inferência a partir da posição dos bits: a largura do barramento e a ordem das linhas
    no A733 não foram conferidas no manual nem no esquema.
- Conclusão: **o problema é de hardware.** Não é o driver aic8800 nem o kernel mainline. Explica
  todas as observações:
  - o KASAN sem autor;
  - os dois kernels falhando;
  - o memtester limpo sem rádio;
  - o reset de hardware visto no BSP.
- Candidatos (a investigar, sem inventar valor):
  1. margem da DRAM no byte 2 (treinamento/ODT/drive do boot0, ou a tensão VDD2L, que o boot0
     põe em 1,075 V no eldo1, contra 0,9 V no esquema);
  2. ruído na alimentação quando o rádio opera (dcdc1, fonte de 5 V);
  3. acoplamento de RF do módulo Wi-Fi com as trilhas da DRAM.
- Testes que mexem em tensão, boot0 ou hardware são gate humano. Relatar à Radxa é público (gate).

## O gatilho é a transmissão; eldo1 a 0,9 V não resolve (30/11/2026, 12:55–14:00)

Mainline `mem=2G` (entrada 6), memtester 4 × ~170 MB × 3 voltas (`lab/testes/wifi-memtester.sh`)
junto com o rádio em modos diferentes, com o NetworkManager parado (`WIFI_SEM_NM=1`), exceto na 1ª
bateria.

| Log (`logs/…-semtx-wifi-memtester`) | Rádio | TX? | Resultado |
|---|---|---|---|
| 20261130-133201 (A2) | interface ativa, sem scan | não | ✅ 0 falhas, 0 oops |
| 20261130-133651 (B2) | 41 scans **passivos** | não | ✅ 0 falhas, 0 oops |
| 20261130-134139 (C2) | 13 scans ativos (pedido de 1 dBm **ignorado**: 18 dBm) | sim | ❌ 3 falhas (bit 18) |
| 20261130-134627 (D2) | scans ativos, 18 dBm | sim | ❌ placa travou aos ~80 s |
| 20261130-135004 | scans ativos, 18 dBm, **eldo1 = 900000 µV** (entrada 9 `teste-eldo09`, decisão 0006) | sim | ❌ 28 falhas (todas bit 18) |

Rodadas com o NetworkManager ligado, que faz scans ativos sozinho: `20261130-125504` (modo "up")
deu 1 falha no bit 18 e 2 oops; `20261130-125945` (passivo) teve corrupção no kernel. Já
`20261130-132643` (ativo, NM ligado) deu 0 falhas. Uma rodada limpa de cada modo e a variação
grande entre rodadas iguais pedem repetição antes de quantificar.

- **O gatilho é o rádio transmitir** (probe requests do scan ativo, tráfego da conexão).
  Receber, trocar de canal e escutar não causam falhas.
- O driver aceita `iw set txpower fixed` (rc=0), mas continua em 18 dBm: não dá para baixar a
  potência por software com o `iw`.
- **VDD2L em 0,9 V (valor do esquema) não resolve.** A tensão do eldo1 não é a causa. O DTB normal
  continua com 1,075 V (decisão 0004); o de 0,9 V fica só em `/boot/teste/eldo09.dtb`.
- Sobram:
  1. queda ou ruído de alimentação no pico de TX (fonte de 5 V, dcdc1 3,3 V, ou o trilho da DRAM
     que alimenta o byte 2);
  2. acoplamento de RF do módulo/antena com as trilhas do byte 2 da DRAM;
  3. margem do byte 2 no treinamento do boot0 (ODT/drive/vref).
- Todos pedem acesso físico ou mexer no boot0 (gate). Testes úteis para o humano:
  - outra fonte de 5 V (mais robusta);
  - antena afastada ou desconectada;
  - osciloscópio no 5 V e no dcdc1 durante o scan ativo;
  - outra unidade da Cubie A7A, para saber se é a placa ou o projeto.

## Antena e adaptador serial (30/11/2026, 15:10–16:00)

Mesmo teste nas rodadas abaixo: `wifi-memtester`, scans ativos, NM parado, mainline `mem=2G`,
4 × ~170 MB × 3 voltas, 13 scans.

| Log (`logs/…`) | Antena | Adaptador TTL | Resultado |
|---|---|---|---|
| (5 rodadas de 12:14–14:00, tabelas acima) | posição original | ligado | 4 de 5 falharam: 48, 3, 28 falhas e 1 travamento |
| `20261130-151453-semtx-wifi-memtester` | **movida** pelo humano | ligado | ✅ 0 falhas, 0 oops |
| `20261130-151950-semtx-wifi-memtester` | movida | ligado | ✅ 0 falhas, 0 oops |
| `20261130-152441-semtx-wifi-memtester` | movida | ligado | ✅ 0 falhas, 0 oops |
| `20261130-154950-semserial-wifi-memtester` | de volta, **perto** da original (não exata) | **desligado** (pinos e USB) | 1 falha ("possible bad address line"), 0 bits de dado, 0 oops |
| `20261130-155445-semserial-wifi-memtester` | idem | desligado | ✅ 0 falhas, 0 oops |

- **A posição da antena muda o resultado**: com a antena movida, 3 de 3 rodadas limpas. Isso
  reforça o **acoplamento de RF** da transmissão nas linhas DQ16/DQ18 da DRAM.
- **Sem o adaptador TTL**, com a antena perto da posição original, as falhas quase sumiram (1 falha
  de endereço, 0 bits de dado em 2 rodadas, contra 4 de 5 rodadas ruins com o adaptador). É
  plausível que os fios do adaptador, presos no conector da placa, captassem o RF e o levassem para
  dentro dela. Isso não está provado: a antena não voltou exatamente ao lugar original. O teste que
  separa os dois efeitos: antena fixa no lugar de agora e adaptador religado; se as falhas voltarem
  fortes, o adaptador é o caminho.
- Nova ferramenta: `lab/run-sem-serial.sh` (`ENTRY_LABEL=<rótulo>`). Troca o `default` do extlinux,
  religa pela tomada, roda o teste por SSH e volta o `default` para `seguro`. Funcionou nas duas
  rodadas.

## Wi-Fi completo com 8 GB, sem o adaptador e com a antena movida (30/11/2026, 16:03–16:20)

`ENTRY_LABEL=teste lab/run-sem-serial.sh wifi-bsp 1800` (mainline KASAN, 8 GB, NM ligado,
`WIFI_SOAK=600`). Log: `logs/20261130-160309-semserial-wifi-bsp`.

- Firmware, `wlan0`, scan e conexão WPA a 5 GHz HE80 (`casa`): todos PASS, IP 10.1.91.115 por DHCP.
- Download pela internet: 81 Mbit/s (com KASAN). Taxas do enlace no fim: RX 360,3 Mbit/s
  (HE-MCS 7), TX 432,4 Mbit/s (HE-MCS 8).
- **10 min de carga contínua: PASS, 0 oops.** Antes (antena na posição original, adaptador ligado),
  essa configuração travava ou corrompia em segundos.
- O iperf não rodou: o processo de espera dos runners usava `grep --line-buffered`, que o BusyBox
  da VM não tem, e morria na hora. Isso afetou também as rodadas anteriores. Corrigido no commit
  00b6e7d (`tail -F | while read`), junto com o novo `lab/checa.sh`.
- Uma rodada só: falta repetir e medir o iperf.

## iperf e repetições da carga (30/11/2026, 16:18–17:00)

O iperf é servidor na placa e cliente na VM (o firewall só deixa 10.1.50.0/24 → 10.1.91.0/24).
Ele precisa de **rota por origem** na placa: sem ela, a placa responde à VM direto pelo `eth0`
(10.1.50.0/24), o firewall vê só metade da conexão e a derruba (`logs/20261130-161819-…`: o
servidor escutou 80 s e nenhuma conexão chegou). Corrigido em `lab/testes/wifi-bsp.sh`
(`ip rule from $IP lookup 91`), commit bd35aa3.

Mainline KASAN, 8 GB, sem o adaptador TTL, antena movida, NM ligado,
`ENTRY_LABEL=teste lab/run-sem-serial.sh wifi-bsp`:

| Log (`logs/…-semserial-wifi-bsp`) | Carga | Download internet | iperf RX / TX da placa (Mbit/s) | oops |
|---|---|---|---|---|
| 20261130-160309 | 600 s ✅ | 81 | — (bug do runner) | 0 |
| 20261130-162428 | 30 s ✅ | 74 | 155 / 195 | 0 |
| 20261130-162925 | 600 s ✅ | 56 | 151 / 184 | 0 |
| 20261130-164324 | 600 s ✅ | 53 | 72 / 185 | 0 |

- **4 de 4 rodadas estáveis com 8 GB** (30 min de carga somados), contra a falha em segundos de
  antes (antena na posição original, adaptador ligado).
- As vazões são com KASAN, que pesa muito: não servem como medida de desempenho. O teto físico é
  o USB 2.0 do hub (480 Mbit/s, dividido). A queda do RX para 72 na última rodada não foi
  investigada (rede doméstica, uma medida só).
- Falta, para fechar o diagnóstico: separar a antena do adaptador (religar o TTL com a antena
  fixa) e medir num kernel sem KASAN.

## O adaptador TTL não é a causa; a posição exata da antena é (30/11/2026, 17:38–17:53)

O humano religou o adaptador TTL (pinos e USB) sem mexer na antena (que segue "perto da
original", desde 15:49). Mesmo teste (`wifi-memtester`, scans ativos, `mem=2G`, entrada 6,
`lab/run-sem-tx.sh`):

| Log (`logs/…-semtx-wifi-memtester`) | Resultado |
|---|---|
| 20261130-173839 | ✅ 0 falhas, 0 oops |
| 20261130-174327 | ✅ 0 falhas, 0 oops |
| 20261130-174815 | ✅ 0 falhas, 0 oops |

Resumo de todas as rodadas com scan ativo:

| Antena | TTL | Rodadas | Com falha |
|---|---|---|---|
| posição original | ligado | 5 | 4 (48, 3 e 28 falhas; 1 travamento) |
| movida | ligado | 3 | 0 |
| perto da original | desligado | 2 | 1 (só 1 falha de endereço, 0 bits de dado) |
| perto da original | ligado | 3 | 0 |
| perto da original, Wi-Fi completo com 8 GB | desligado | 4 | 0 |

- **O TTL não muda o resultado.** A hipótese de os fios captarem o RF não se confirma.
- **A posição exata da antena decide**: na posição original, falha quase sempre; um pequeno
  deslocamento basta para ficar limpo. Isso é coerente com acoplamento de RF de campo próximo
  entre a antena e as trilhas ou os componentes do byte 2 da DRAM (DQ16/DQ18).
- Para o relato: descrever (com foto) a posição original da antena e a atual. Isso é com o humano.
- Recomendação prática: fixar a antena longe da região da DRAM e do SoC (ou usar uma antena
  externa com cabo mais longo, fora do gabinete).
