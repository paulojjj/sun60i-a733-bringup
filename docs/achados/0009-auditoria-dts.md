# Achado 0009 — Auditoria do DTS: retrato BSP × mainline (plano 0001, Fase 0)

Issue #22. Data: 30/11/2026. Placa Cubie A7A V1.10, 8 GB, adaptador TTL desconectado.

## Como foi medido

- `lab/testes/retrato.sh` (só leitura) roda na placa e despeja: FDT carregado (`/sys/firmware/fdt`),
  `regulator_summary` + sysfs, `clk_summary`, genpd, GPIOs, pinmux/pinconf, interrupções, `iomem`,
  drivers de plataforma, `devices_deferred`, `lsusb`, módulos e avisos do dmesg.
- `lab/retrato-compara.py` casa os nós pelo endereço (os nomes diferem entre BSP e mainline), os
  reguladores pela trilha do PMIC e os pinos pelo nome, e gera `dados-0009/compara.md`.
- Coletas (sem serial, `lab/run-sem-serial.sh`, commit do repositório `fd445f4`):
  - BSP: `ENTRY_HOST=10.1.50.113 ENTRY_LABEL=seguro lab/run-sem-serial.sh retrato 300` —
    5.15.147-10-a733, `logs/20261130-161723-semserial-retrato` → `dados-0009/retrato-bsp.txt.gz`.
  - mainline: `ENTRY_LABEL=teste lab/run-sem-serial.sh retrato 300` — 7.4.0-rc1-a733bringup-kasan+
    #11 (kernel de laboratório do Wi-Fi: base B + USB/combophy LAB, worktree `../wt/wifi-k`
    @ 8f7ee9cf8) → `dados-0009/retrato-mainline.txt.gz`.
  - Ambos: `RESULT retrato PASS`, 21 seções, 0 oops.
- `BSP.dts` e `mainline.dts` são a árvore realmente carregada (depois das correções do U-Boot).

## Resultados

### 1. Tensões: todas iguais ao BSP

As 37 trilhas reguláveis do AXP318W (aldo1–6, bldo1–5, cldo1–5, dcdc1–9, dldo1–6, eldo1–6) têm **a mesma tensão** nos dois lados (inclusive eldo1 =
1,075 V, dcdc6 = 0,56 V, dcdc7 = 1,08 V, dcdc9 = 1,24 V). Diferenças só de ligado/desligado:

| trilha | BSP | mainline | leitura |
|---|---|---|---|
| aldo5 `vcc-ac101-codec` | ligada | desligada | codec de áudio sem driver no mainline; sem efeito hoje |
| bldo4 `vcc18-codec` | ligada | desligada | idem |
| dc1sw1, dc1sw2 | ligadas | `swout1`, `swout2` | **mesma coisa, outro nome**: são as saídas SWOUT1/SWOUT2 do AXP318W (esquema pág. 4); ligadas nos dois lados |
| `usb0-vbus` (PL2), `usb1-vbus` (PM5) | fixas, ligadas | não existem | chaves de VBUS das portas USB-A; ver Fase 1 |
| `eeprom_wp` (PC7) | fixa, ligada | — (vira `wp-gpios`) | ver item 3 |
| `vdd_sys` 0,9 V | fixa | não existe | regulador fictício do BSP (sem GPIO) — a confirmar |

### 2. Nós que só o BSP ativa (o que falta no mainline)

Entre os 96 nós só do BSP, os que importam para "Debian sem interface gráfica" (lista completa em
`dados-0009/compara.md`):

| bloco | BSP | mainline | prioridade |
|---|---|---|---|
| EHCI/OHCI 0 e 1 (`4101000`, `4200000`) | okay | nós existem, **disabled** | alta: portas USB 2.0 |
| eMMC/SDC2 `4022000` (pinos PC0–PC16) | okay | disabled | média: a placa V1.10 tem eMMC? conferir |
| SPI0 `2540000` (PC2–PC4, PC12) + flash W25Q64JW | okay | sem nó | média (não gravar: gate) |
| PCIe `6000000` + PERST/WAKE (PE13 `reset`, PE12 `wake`) | okay | nó fora do soc, sem GPIO | M3 |
| R-TWI2 `7085000` (PL4/PL5) | okay | disabled | baixa: descobrir o que está no barramento |
| watchdog `2050000`, THS (sensor térmico) `2522000`, GPADC, LRADC | okay | sem nó | média: watchdog e temperatura |
| PWM, IR, áudio (I2S0/I2S3, detecção de fone PB2/PL11), GPU, VE, NPU, vídeo | okay | sem nó | fora do escopo |

### 3. Polaridade do write-protect da EEPROM — o mainline está certo, o BSP não protege

- BSP: PC7 como regulador fixo `eeprom_wp`, ativo em nível alto, **ligado** → pino em 1.
- mainline: `eeprom@50 { wp-gpios = <&pio 2 7 GPIO_ACTIVE_LOW>; }` → pino em 0 (`gpio-71 wp out lo`).
- Esquema V1.10, pág. 19 (`dados-0009/esquema-p19-eeprom-wp.png`): o WP do BL24C16F tem pull-up
  de 10 kΩ (R207) para ALDO1, e o MOSFET N Q10 (WNM6002) com gate em `PC7_EEP_WP` o puxa para o
  terra. Logo **PC7 = 1 → WP = 0 → gravável**; PC7 = 0 → WP = 1 → protegida.
- Conclusão: `GPIO_ACTIVE_LOW` do mainline corresponde ao hardware; o BSP deixa a EEPROM sempre
  gravável. Nada a corrigir no mainline.

### 4. Clocks

107 clocks com o mesmo nome nos dois lados; 22 com taxa ou ativação diferentes. Os que contam:

| clock | BSP | mainline | leitura |
|---|---|---|---|
| `gmac0-phy` | 25 MHz, ligado | 150 MHz, desligado | já testado no achado 0007: o PHY tem cristal próprio; sem efeito |
| `iosc` | 16 MHz | 14,39 MHz medido | oscilador RC interno; o mainline mede, o BSP usa o nominal |
| `npu`, `gpu0`, `pll-de`, `ve-enc0` | taxas do BSP | outras | sem driver no mainline; sem efeito |

### 5. Pinos

Fora os blocos do item 2, os pinos em uso coincidem (SD em PF0–PF5, Ethernet em PH0–PH15, I2C
PG8/PG9, PL0/PL1, PL12/PL13, reset do PHY PH16, LEDs PJ26/PJ27, Wi-Fi PM0/PM1). A UART0 (PB9/PB10)
só aparece no mainline porque o BSP não a reserva pelo pinctrl.

### 6. USB

Os dois lados enumeram o hub `1a40:0101` e o Wi-Fi `a69c:8d80` no xHCI. O BSP tem ainda os
barramentos EHCI/OHCI (vazios no momento da coleta) que no mainline estão desligados.


## Fase 1 — conferência no esquema V1.10 (30/11/2026)

### USB: quem alimenta cada porta (pág. 14, `dados-0009/esquema-p14-usb.png`)

| sinal | pino | chave | saída | alimenta |
|---|---|---|---|---|
| `USB0-DRVVBUS` | PL2 | U2 SGM2576 (EN com pull-down de 100 kΩ, R56) | `VCC5V0_USB30_OTG` | VBUS da porta USB-A de baixo (USB 3) |
| `USB_HOST_EN` | PM5 | U5 SGM2576 (EN com pull-down de 100 kΩ, R65) | `VCC5V0_USB20` | VBUS da porta USB-A de cima e do conector J4 (duas USB 2.0) |

- O hub FE1.1s (U6) é alimentado por `VCC_3V3_USB20HUB` ← DCDC1, sem chave: por isso o Wi-Fi
  (porta 4 do hub) funciona mesmo sem VBUS nas portas.
- Pares de dados: o upstream do hub vai para o par `USB2` do SoC (o que o xHCI/DWC3 usa no
  mainline: hub em `xhci-hcd` bus 1). A porta USB-A de baixo tem o par USB 2.0 em `USB1-DM/DP`
  (EHCI1/OHCI1 @ `4200000`, desligado no mainline) e as linhas SuperSpeed `USB_SS*` no combophy
  (DWC3). `USB0` vai para o USB-C (pág. 15, OTG = EHCI0/OHCI0/UDC @ `4100000`).
- Leitura do R-PIO no BSP (`lab/testes/pio-regs.sh`, só leitura, layout NCAT2 do driver mainline;
  controles PM0/PM1 = saída em 1 e PL0 = função 2 conferem):
  `PL2 mux=1 dado=1`, `PM5 mux=1 dado=1` → **o BSP liga as duas chaves de VBUS**
  (`logs/20261130-173210-semserial-pio-regs`).
- Leitura no mainline (mesmo teste, `ENTRY_LABEL=teste lab/run-sem-serial.sh pio-regs 120`,
  `logs/20261130-175512-semserial-pio-regs`; controles PM0/PM1/PL0 iguais ao BSP):
  `PL2 mux=1 dado=1` (o U-Boot deixa ligado; o kernel não reserva o pino) e
  **`PM5 mux=15` (pino desligado, alta impedância)** → com o pull-down de 100 kΩ do EN do U5,
  **a porta USB-A de cima e o J4 ficam sem 5 V no mainline**. A porta de baixo tem 5 V (por
  herança do U-Boot), mas o par USB 2.0 dela não funciona porque EHCI1/OHCI1 estão desligados;
  só dispositivos USB 3 enumerariam nela, pelo DWC3.

### PCIe (pág. 16, `dados-0009/esquema-p16-pcie.png`)

- Conector FPC J3 (2×8): 5 V direto de `VCC5V0_SYS` (sem chave), `POWER-EN` ← `PCIE_PWR_EN` (PE11),
  `WAKE` ← PE12, `CLKREQ` ← `PCIE-CLKREQn`, `RESET` ← PE13. WAKE, CLKREQ e PERST passam por
  conversores de nível com MOSFET (Q4–Q6, não inversores) entre VCC-PE e 3,3 V.
- O BSP reserva PE12 (`wake`) e PE13 (`reset`), mas não PE11. O nó `pcie@6000000` do mainline não
  tem `reset-gpios` nem regulador/`POWER-EN`. Fica para o M3.

### Demais itens

- **dc1sw1/dc1sw2** = SWOUT1 (`VCC33-LCD`, "3.3V with ON/OFF") e SWOUT2 (`VCC-CARD`, `VCC-3V3`,
  `VCC-eMMC`) do AXP318W (pág. 4). Já existem no mainline como `swout1`/`swout2`. Resolvido.
- **R-TWI2** (PL4/PL5, `S_TWI2_*`): vai para o codec de áudio AC101 (pág. 12). Fora do escopo.
- **eMMC/SPI**: a pág. 9 tem um soquete de módulo eMMC/UFS (`EMMC_UFS_NOR`, `eMMC_PLUG`/`UFS_PLUG`)
  e a flash SPI W25Q64 (SPI0). No retrato do BSP os pinos do SDC2 estão em `gpio_in` (estado de
  repouso), coerente com soquete vazio — **confirmar com o humano** se há módulo eMMC/UFS. Mexer na flash
  SPI é gate humano; não fazer.

### Patch candidato (gate humano: regulador em DT)

Dois `regulator-fixed` de 5 V (`vcc5v0-usb30-otg` em PL2, `vcc5v0-usb20` em PM5, ativos em nível
alto, `vin-supply` = 5 V do sistema), usados como `vbus-supply`/`phy-supply` do `usbphy` e com
EHCI1/OHCI1 ligados. Precisa de autorização humana antes de testar (regra 2 do CLAUDE.md).

### Teste do fragmento VBUS (gate aprovado pelo humano em 30/11/2026)

DTB = DTB instalado em `/boot/teste` + `patches-lab/usb-vbus/cubie-a7a-usb-vbus.dts-frag` (diff
normalizado: só os 2 reguladores, `usb1_vbus-supply` e `okay` em usbphy/EHCI1/OHCI1), entrada
`teste-usbvbus` (`/boot/teste/usbvbus.dtb`, md5 e1f5e868…). Mesmo kernel #11. Pendrive USB 2.0
(Lexar 16 GB) na USB-A de cima e SSD USB 3 (A-DATA SD600Q) na de baixo. Placa sem eMMC/UFS
(confirmado pelo humano). Teste `lab/testes/usb-vbus.sh` (leitura de 128 MiB com `dd`, só leitura).

| | controle (`ENTRY_LABEL=teste`) | fragmento (`ENTRY_LABEL=teste-usbvbus`) |
|---|---|---|
| PL2 / PM5 | 1 / desligado (mux 15) | 1 / 1 |
| reguladores | — | `vcc5v0-usb30-otg` e `vcc5v0-usb20` enabled |
| pendrive USB 2.0 (cima) | não aparece | hub porta 1, 480M, `usb-storage`, **28,7 MB/s** |
| SSD USB 3 (baixo) | não aparece | DWC3 SuperSpeed 5000M, `uas`, **163 MB/s** |
| EHCI1/OHCI1 | — | sobem (`ehci-platform`, `ohci-platform`), sem dispositivo |
| resultado | `RESULT usb_vbus FAIL (0 discos)` | `RESULT usb_vbus PASS` |

Logs: `logs/20261130-182139-semserial-usb-vbus` e `logs/20261130-182347-semserial-usb-vbus`
(`dados-0009/usb-vbus-controle.txt.gz`, `usb-vbus-usbvbus.txt.gz`). Placa voltou ao seguro nos dois.

Em aberto:
- No controle o SSD da porta de baixo também não apareceu, embora PL2 já estivesse em 1. Causa não
  investigada (talvez o VBUS herdado do U-Boot só suba depois da varredura do DWC3, ou haja algo no
  usbphy); o fragmento resolve.
- ~~O par USB 2.0 da porta de baixo (EHCI1) não foi exercitado~~ → **testado** (rodada 2, abaixo).

Rodada 2 (o humano trocou os dispositivos de porta): pendrive USB 2.0 na porta de **baixo** e SSD
numa das portas do **J4**.
- mainline + fragmento (`logs/20261130-183207-semserial-usb-vbus`): pendrive no **EHCI1**
  (`ehci-platform`, 480M), **27,5 MB/s** → EHCI1 + VBUS da porta de baixo funcionam. O SSD no J4
  **não aparece**: nenhuma mensagem do hub nas portas 2/3, com `vcc5v0-usb20` ligado e PM5 = 1.
- Controle no BSP, mesma disposição (`logs/20261130-183526-semserial-usb-vbus`): igual — pendrive
  no `sunxi-ehci` (26,4 MB/s), SSD no J4 ausente. **Não é o DT do mainline.** Falta separar o
  dispositivo da porta (trocar de porta ou de dispositivo).
- Incidente: na volta ao seguro do teste no BSP a placa não partiu. O adaptador TTL tinha sido
  religado (`/dev/ttyUSB0`, 17h52) e o `run-sem-serial.sh` religa sem TX em break (issue #10).
  Recuperada com `console.py boot --entry 1`. O `run-sem-serial.sh` agora recusa rodar com o
  adaptador presente (commit f59afbb em `t/21-wifi-bsp`); usar `run-sem-tx.sh` (`teste-usbvbus` =
  entrada 10).

Rodada 3 (`ENTRY=10 lab/run-sem-tx.sh usb-vbus 300`, `logs/20261130-184821-semtx-usb-vbus`):
pendrive na **mesma porta do J4** onde o SSD falhou e SSD de volta na porta de baixo.
- Pendrive no J4 → porta 2 do hub, 480M, **28,8 MB/s** → **essa porta do J4 funciona**; a falha da
  rodada 2 era do SSD.
- O SSD na porta de baixo **também não apareceu** (na rodada 1, com o mesmo DTB, apareceu em
  SuperSpeed): nenhuma mensagem, nem tentativa em USB 2.0 pelo EHCI1. Junto com a falha no J4 nos
  dois kernels, aponta para o **SSD/cabo** (alimentação ou encaixe), não para o DT.

Rodada 4 (`logs/20261130-185206-semtx-usb-vbus`): pendrive na **outra porta do J4** e SSD
reencaixado pelo humano na porta de baixo → `RESULT usb_vbus PASS`. Pendrive na porta 3 do hub
(480M, **29,8 MB/s**), SSD em SuperSpeed (`uas`, 5000M, **159 MB/s**). Confirma que a ausência
do SSD era mau contato.

**Resumo das 4 portas USB-A com o fragmento VBUS (mainline):**

| porta | barramento | resultado |
|---|---|---|
| USB-A de cima | hub porta 1 (DWC3, VBUS PM5) | ok, 28,7 MB/s (USB 2.0) |
| USB-A de baixo, USB 2.0 | EHCI1 (VBUS PL2) | ok, 27,5 MB/s |
| USB-A de baixo, USB 3 | DWC3 SuperSpeed (VBUS PL2) | ok, 159–163 MB/s |
| J4 (duas portas) | hub portas 2 e 3 (VBUS PM5) | ok, 28,8 e 29,8 MB/s |

Sem o fragmento, a USB-A de cima e o J4 não têm 5 V e a parte USB 2.0 da porta de baixo não
funciona (EHCI1 desligado).

Rodada 5 (`logs/20261130-190644-semtx-usb-vbus`): SSD reencaixado na **porta 2 do J4** (a mesma da
rodada 2) e um segundo dispositivo USB 3 (pendrive PNY `154b:00ed`) na porta de baixo.
- Pendrive PNY: SuperSpeed 5000M, **88,3 MB/s** → o USB 3 da porta de baixo funciona com outro
  dispositivo.
- SSD na porta 2 do J4: **não aparece de novo**, sem nenhuma mensagem do hub. Essa porta funciona
  com o pendrive USB 2.0 (rodada 3), e o SSD falhou nela também no BSP (rodada 2). Então o
  problema é **o SSD numa porta USB 2.0 atrás do hub**, não o DT nem mau contato. Hipóteses não
  testadas: corrente de partida do SSD acima do que essa chave/hub tolera, ou a ponte USB do SSD
  não funcionando em USB 2.0. Separar isso exige medir a corrente ou testar o SSD em outra porta
  USB 2.0 (fora do escopo do DT).

### Watchdog (30/11/2026)

- Mainline: o driver `sunxi_wdt` já tem `allwinner,sun55i-a523-wdt`. O BSP do A733
  (radxa/allwinner-bsp @ cubie-aiot-v1.4.6, `sun60iw2p1.dtsi`) usa `allwinner,wdt-v103` em
  `0x2050000`, IRQ **SPI 106**. No `sunxi_wdt.c` do BSP, `wdt_v103_reg` (ctrl 0x0c, cfg 0x10, mode
  0x14, shift 4, máscara 0x03, valor 0x01, chave 0x16AA0000) é idêntico ao `sun55i_wdt_reg` do
  mainline, e o BSP do A523 usa o mesmo `wdt-v103`. Logo o A733 usa o driver do A523 sem mudança.
- Teste (`lab/testes/watchdog.sh`, entrada `teste-wdt` = DTB do VBUS + nó do watchdog,
  `ENTRY=11 lab/run-sem-tx.sh watchdog 120`):
  - probe: `sunxi-wdt 2050000.watchdog: Watchdog enabled (timeout=16 sec)`; o **systemd assume o
    watchdog sozinho** (config do lab `RuntimeWatchdogSec=15`, M0) e a placa fica de pé → a
    alimentação funciona;
  - para medir o reset, o teste põe `RuntimeWatchdogSec=0` em `/run/systemd/system.conf.d/`
    (tmpfs; o systemd 247 não aceita `off`), arma com 10 s, alimenta 20 s (sem reset) e para:
    a última marca na serial antes do BOOT0 foi **9,0 s** nas duas rodadas
    (`logs/20261130-191844-semtx-watchdog`, `logs/20261130-192645-semtx-watchdog`, a 2ª com a
    interrupção corrigida para 4 células) → reset entre ~9 e ~10,5 s após o último keepalive,
    compatível com 10 s. A resolução (~1 s) não separa um erro de ~8% (oscilador de 26 MHz).
- Patches upstream prontos em `patches-lab/watchdog/` (binding + nó no dtsi).
- **THS (sensor de temperatura):** o `sun8i_thermal` do mainline não tem A523 nem A733: seria
  portar driver do BSP → gate humano.

## Tabela de rastreabilidade (30/11/2026)

Bloco por bloco: o que o BSP faz, o que o esquema V1.10 mostra e onde o mainline está. "Base B" =
DTS do PR #17. Fontes: `dados-0009/BSP.dts`, `dados-0009/mainline.dts`, esquema
(`~/a733-downloads/esquema/`, link em `docs/fontes.md`).

| bloco | BSP | esquema (pág.) | mainline | estado | evidência / próximo passo |
|---|---|---|---|---|---|
| Trilhas do AXP318W (37) | tensões do BSP | pág. 4 | mesmas tensões; eldo1 1,075 V (decisão 0004) | ok | item 1 acima |
| aldo5/bldo4 (codec) | ligadas | pág. 12 (AC101) | desligadas | fora do escopo | sem driver do AC101 |
| SWOUT1/SWOUT2 | `dc1sw1/2` | pág. 4 | `swout1/2` | ok | só o nome muda |
| UART0 PB9/PB10 | ok | pág. 7 e 16 (40 pinos) | ok | ok | console do lab |
| SD (SMHC0, PF0–PF5) | ok | pág. 15 | ok | ok | raiz do teste |
| eMMC/UFS (SMHC2) | okay | pág. 9, soquete | disabled | não se aplica | humano confirmou: sem módulo |
| SPI0 + W25Q64JW | okay | pág. 9 | sem nó | adiado | gravar/ler flash = gate |
| Ethernet gmac0 + PHY Maxio (reset PH16) | rgmii, tx 12/rx 10 | pág. 18 | `rgmii-id`, TX 2160 ps | ok (M2 aberto) | achado 0007; faltam 24 h e 20/20 boots |
| EEPROM WP (PC7) | regulador fixo ligado | pág. 19, Q10 inverte | `wp-gpios` ativo baixo | ok (mainline certo) | item 3 acima |
| LEDs PJ26/PJ27 | ok | pág. 19 | ok | ok | — |
| Botões | — | pág. 19: POWKEY (PMIC), UBOOT/FEL, RESET | PEK do AXP318W | ok | não há botões no LRADC |
| LRADC0 / GPADC3–6 | okay | pág. 6: divisores BOOT-SEL, BOARD-ID, DDR-PARA | sem nó | não se aplica | só o boot ROM lê; nada a fazer |
| USB xHCI/DWC3 + combophy | ok | pág. 14 | só no LAB (`wifi-k`) | hacks LAB | achado 0008; virar patch depois da série do Alastair |
| VBUS PL2 / PM5 | reguladores fixos | pág. 14, U2/U5 SGM2576 | sem nó | **patch pronto** (VBUS) | `patches-lab/usb-vbus/`; revisão humana |
| EHCI/OHCI 0 e 1 | okay | pág. 14/15 | disabled | **patch pronto** (no VBUS) | 4 portas testadas |
| Wi-Fi PM0/PM1 | always-on | pág. 13 | só no LAB | DTS LAB | gate aprovado; entra com o USB |
| Watchdog `2050000` | okay | — | sem nó | **patch pronto** | `patches-lab/watchdog/`; reset ~9–10 s |
| THS `2522000` | okay | — | sem driver | gate | portar driver = gate humano |
| Ventoinha (pwm-fan) | `s_pwm0_7` em PL9 | pág. 19, Q1 AO3416A | sem driver de PWM do A523/A733 | bloqueado | depende de driver de PWM e do THS |
| PCIe + PERST PE13 / WAKE PE12 / POWER-EN PE11 | PERST/WAKE | pág. 16, J3 | nó sem GPIO | M3 | sem adaptador NVMe |
| R-TWI2 PL4/PL5 | okay | pág. 12 (AC101) | disabled | fora do escopo | áudio |
| Áudio, GPU, VE, NPU, vídeo, IR | okay | — | sem nó | fora do escopo | SPEC: sem interface gráfica |

Conclusão: para "Debian sem interface gráfica", o que falta e cabe sem driver novo já tem patch
(VBUS+EHCI/OHCI, watchdog). O resto depende de driver novo (THS, PWM), da série USB 3 de outro
autor ou do M3 (PCIe).

## Próximos passos

1. Preparar o patch upstream do VBUS (depende da série USB 2.0 do Alastair D'Silva, ainda não
   aplicada no mainline).
2. ~~Tabela de rastreabilidade~~ feita (acima).
3. Candidatos a patch (cada um com teste no lab): EHCI/OHCI + VBUS, watchdog, THS.

## Limitações

- O mainline medido é o kernel LAB do Wi-Fi, não o DTS limpo do PR #17; os nós USB/combophy dele
  são LAB.
- Retrato de um instante: estados ligados/desligados podem mudar com o uso.
- Ferramentas: `lab/testes/retrato.sh`, `lab/retrato-compara.py` (commit 9c37b68 e seguinte).
