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
| dc1sw1, dc1sw2 | ligadas | não existem | o driver/DT mainline não expõe as chaves dc1sw — **a verificar** no esquema o que alimentam |
| `usb0-vbus` (PL2), `usb1-vbus` (PM5) | fixas, ligadas | não existem | VBUS das portas USB 2.0; ver item 4 |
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

## Próximos passos (Fase 1)

1. Conferir no esquema, um por um, os itens "a verificar": dc1sw1/dc1sw2, VBUS PL2/PM5 e a quem
   servem EHCI0/EHCI1, eMMC na V1.10, o que fica no R-TWI2.
2. Montar a tabela de rastreabilidade linha a linha (nó/propriedade × BSP × esquema × datasheet).
3. Candidatos a patch (cada um com teste no lab): EHCI/OHCI + VBUS, watchdog, THS.

## Limitações

- O mainline medido é o kernel LAB do Wi-Fi, não o DTS limpo do PR #17; os nós USB/combophy dele
  são LAB.
- Retrato de um instante: estados ligados/desligados podem mudar com o uso.
- Ferramentas: `lab/testes/retrato.sh`, `lab/retrato-compara.py` (commit 9c37b68 e seguinte).
