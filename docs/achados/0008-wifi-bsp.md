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
