# 0006 — Base B (sunxi/for-next + séries): montagem e revisão dos reguladores

Data: 29/11/2026 · Issue #16 · Branch `t/16-base-sunxi-for-next` · Decisão: `docs/decisoes/0003-base-sunxi-for-next.md`

## Montagem

- Base `sunxi/linux.git` @ `abcb290978fb`, nove séries de `series.txt` aplicadas com `b4 shazam`,
  depois `patches/0001-0005`. Todas aplicam (log: `logs/build-base-b.log`). Build completo: 55 min, EXIT=0, em 29/11 às 20h15, feito pelo kernel-dev em `../wt/work-b`. O DTB da A7A foi recompilado às 21h10 com o patch 0006. Artefatos em `out/` (`7.4.0-rc1-a733bringup+`).
- Três patches upstream não aplicam como foram postados. Em cada um, uma única linha de contexto
  diverge da base. Eles foram rebaseados em `patches/` sem mudar as linhas `+`/`-`:
  Mazzini v3 1/3, AXP318W v9 5/5 e GMAC210 v3 1/5.
- O `build.sh` usa por padrão `CROSS_COMPILE=aarch64-linux-gnu-`. Na VM do lab só existe o
  `aarch64-none-elf-`, então é preciso exportar `CROSS_COMPILE=aarch64-none-elf-`.

## Reguladores: DTS do Andre (v6) × BSP em execução

Fontes:
- **DTS**: `sun60i-a733-cubie-a7a.dts` da série v6 (aplicada em `work/linux`).
- **BSP**: `docs/achados/0004-bsp/45-regulator_summary.txt`, tensão real com o kernel BSP rodando
  (M1).
- **Esquema**: Radxa Cubie A7A, págs. 4 e 7 (imagens `0006-base-b/70..74-*.png`).

O núcleo de reguladores do Linux faz duas coisas que importam aqui:
1. Se a tensão atual estiver fora de `[min, max]`, ele **reprograma** o PMIC no probe.
2. ~30 s depois do boot, ele **desliga** os trilhos com nó no DT, sem `always-on` e sem
   consumidor.

Os trilhos **sem nó** no DT (eldo2–5, aldo2–4, aldo6, bldo3, bldo5, cldo4, dldo2–5) ficam sem
restrições e **não são tocados**.

| Trilho | Nome no DTS | DTS min–max (mV) | always-on | BSP (mV) | Situação |
|---|---|---|---|---|---|
| dcdc1 | vcc-wifi-hub-pci-gpio-led | 3300 | sim | 3300 | ok |
| dcdc2 | vdd-sys-dram-ve-combo | 800 | sim | 800 | ok |
| dcdc3 | vdd-cpub | 800–1050 | sim | 800 | ok |
| dcdc4 | vdd-gpu | 800–960 | não | 800 | ok. Sem driver de GPU: deve desligar em 30 s (esperado) |
| dcdc5 | vdd-cpul | 800–1050 | sim | 800 | ok |
| dcdc6 | vcc-draml-vddq | 500–600 | sim | 560 | ok |
| dcdc7 | vcc-dram | 1050–1100 | sim | 1080 | ok |
| dcdc8 | vcc-ufs-io | 1200 | não | 1200 | ok. Sem UFS: pode desligar |
| dcdc9 | eldo-input | 1240–1260 | não | 1240 | ok. Fica ligado porque é `eldoin-supply` |
| **eldo1** | **vcc09-lpddr5** | **900** | sim | **1075** | **DIVERGE: o kernel vai baixar de 1,075 V para 0,9 V com a DRAM em uso** |
| eldo6 | vdd-cpus-usb | 800 | sim | 800 | ok |
| aldo1 | vcc-pl-usb | 3300 | sim | 3300 | ok |
| aldo5 | vcc-ac101-codec | 3300 | não | 3300 | ok. Sem consumidor: pode desligar (só o codec) |
| bldo1 | vcc-pe-pk-mcsi | 1800 | não | 1800 | ok. Consumidor: `vcc-pe-supply` |
| bldo2 | vcc-lvds-lcd | 1800 | não | 1800 (sem uso) | ok |
| bldo4 | vcc18-codec | 1800 | não | 1800 | ok |
| cldo1 | vcc18-lpddr | 1800 | sim | 1800 | ok |
| cldo2 | vcc18-hdmi | 1800 | não | 1800 | ok |
| cldo3 | vcc-pll-dram-avcc | 1800 | sim | 1800 | ok |
| cldo5 | vcc-pc-combo | 1800 | não | 1800 | ok. Consumidor: `vcc-pc-supply` |
| dldo1 | vcc-efuse | 1800 | sim | 1800 | ok |
| dldo6 | vcc-ufs | 2500 | não | 2500 | ok |
| swout1 | vcc-pd-pj-lcd-ephy | — | não | 3300 (dc1sw1) | ok. Consumidores: PHY e `vcc-pd/pj` |
| swout2 | vcc-io-sd-emmc-ph-usb | — | sim | 3300 (dc1sw2) | ok |
| rtcldo | vcc-rtc | 1800 | sim | 1800 | ok |

### Divergência crítica: eldo1 (LPDDR5 VDD2L)

- O **esquema** marca ELDO1 = **0,9 V** → `VCC09-VDD2L` (pág. 4, imagem 71). O DTS do Andre segue o
  esquema.
- O **BSP em execução** mostra o eldo1 a **1,075 V**. O kernel BSP declara 500–1500 mV, sem tensão
  fixa, então quem programou 1,075 V foi o boot0/U-Boot, na inicialização da DRAM. O mainline sobe
  com o mesmo bootloader e por isso também encontra 1,075 V.
- Consequência: no probe do AXP318W, o mainline muda o VDD2L da LPDDR5 de 1,075 V para 0,9 V com a
  DRAM em uso. Isso pode funcionar, como pode corromper a memória ou travar.
- Ainda não se sabe por que o boot0 usa 1,075 V: perfil de DRAM, frequência ou erro de tabela.

**Decisão do humano (29/11/2026, ~21h):** opção 1, com tensão fixa. Ela está em
`patches/0006-LAB-ONLY-cubie-a7a-keep-eldo1-at-1.075V.patch`, que nunca vai para upstream.

Opções que foram apresentadas:
1. **Primeiro boot conservador (recomendo):** um patch local, só do lab, que deixa o eldo1 com
   `min = max = 1075000` (fonte: medição no BSP). Ou então que tira o `min/max` do eldo1, e aí o
   kernel não toca na tensão. Assim o primeiro boot fica sem essa variável. Depois o 0,9 V pode ser
   testado isoladamente, com `memtester`.
2. Subir com o DTS como está (0,9 V) e observar. O risco fica na DRAM, mas o kernel seguro (BSP)
   continua no menu do extlinux, então o lab se recupera desligando a energia.
3. Perguntar ao Andre e ao Enzo na lista qual tensão o boot0 deles usa. Isso também vale como
   relato da A7A.

### Divergências menores (sem risco elétrico, a reportar)

- `vcc-pk-supply = <&reg_aldo1>` (3,3 V). No esquema, VCC-PK vem do **BLDO1 (1,8 V)**, junto
  com VCC-PE e VCC-MCSI. A v7 do Enzo já corrige isso (decisão 0003). Com a detecção automática de
  tensão do pinctrl (série 2) o efeito é menor, mas o valor está errado.
- `vcc-pg-supply = <&reg_aldo1>` confere com o esquema: VCC-PG vem de VCC-PL (ALDO1) pelo RA19 0R. O BLDO5 → VCC-PG da pág. 4 é uma opção de montagem. Do mesmo modo, VCC-PD (R251) e VCC-PJ (R107) vêm de VCC33-LCD (SWOUT1), como no DTS.

## Riscos ainda abertos (fora do regulador)

- Não há nó de watchdog. Um travamento só se recupera desligando a tomada (o lab já faz isso).
- Não há `reserved-memory` para o BL31: conferir se a memória do ATF fica fora do Linux.
- Sem OPP/cpufreq, as CPUs ficam na frequência que o bootloader deixou.
- `EEPROM_AT24=y` no fragmento: a EEPROM da placa está no DTS (`vcc-supply = aldo1`).
