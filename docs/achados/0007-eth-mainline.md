# Achado 0007 — Ethernet no mainline (base B): PHY ausente e TX lento

Data: 29/11/2026. Kernel: 7.4.0-rc1, base B (`sunxi/for-next` @ `abcb290978fb` + séries de `series.txt`
+ `patches/0001–0006`). Placa: Cubie A7A do lab, cartão de teste, entrada "2: teste".
Arquivos citados: `0007-eth-mainline/`.

## Resumo

- O 1º boot do mainline dava panic por `root=UUID=` sem initramfs. Corrigido com `root=PARTUUID=` na entrada
  "teste" (`lab/prep-placa.sh`).
- **PHY ausente** (`MDIO device at address 1 is missing`): corrigido com o compatible por ID
  `ethernet-phy-id7b74.4412`, como no DT do BSP (achado 0004). Sem o ID, o phylib lê o ID na varredura do
  barramento antes de soltar o reset do PHY (PH16), que só é liberado quando o dispositivo é registrado.
- **TX lento**: com `tx-internal-delay-ps = <1620>` o TX ficou em 106 Mbit/s, com 1066 retransmissões em 5 s
  `[04]`. Com 2160 ps, o valor do BSP (`tx-delay = 12` × 180 ps), o TX vai a 931–938 Mbit/s com 0
  retransmissões `[05]` `[10]`.
- Resultado final `[10-final-*]`: boot com 0 erros no dmesg, link 1000/Full, DHCP, ping 0 % de perda, **TX 938 Mbit/s**,
  **RX 843 Mbit/s**, 0 erros de interface. O eldo1 lido no mainline dá **1075 mV** (decisão 0004) `[10-final-teste-diag]`.

## Hipótese descartada: clock de 25 MHz do PHY

No BSP o `gmac0-phy` fica ligado a 25 MHz (`aw,soc-phy-clk-en`), e o mainline não o liga. Testei um patch no
`dwmac-sun55i` que pedia um clock `phy` opcional:

- com o clock e compatible c22, o PHY continuou ausente `[02]`;
- com o clock e compatible por ID, o PHY funcionou `[03]`;
- **controle sem o clock** e com compatible por ID: `gmac0-phy` desligado e o PHY funciona igual, com TX 932 Mbit/s `[06]`.

Conclusão: nesta placa o PHY não depende do clock da SoC. O patch foi descartado. Ele está guardado no branch
`keep/phy-clock-experiment` da worktree `../wt/work-b/linux`.

## Pendências

- ~~RX entre 843 e 872 Mbit/s~~ — **resolvido sem mudar nada no kernel** (ver a seção abaixo).
- O `checkpatch` aponta `ethernet-phy-id7b74.4412` como não documentado. É um falso positivo conhecido: o padrão está em
  `ethernet-phy.yaml`. **Confirmado:** `make CHECK_DTBS=y` do DTB da A7A não dá nenhum aviso `[13-dtbs-check]`.
- Bug do lab corrigido no caminho: o `eth.sh` lia `bits_per_second` com `-F': '`, mas o iperf3 3.9 usa TAB, e por isso
  sempre dava 0. Os números de "iperf 0" em logs anteriores devem ser ignorados.

## RX: nova medição (29/11/2026 ~22h15) — 938 Mbit/s

Mesmo build da rodada final (`out/`, `repo_sha` 2539403, 7.4.0-rc1, patches 0001–0006). Nada mudou no DT nem no driver.

- `lab/run.sh out rxperf` (novo `lab/testes/rxperf.sh`, iperf3 `-R` de 10 s, CPU por núcleo lida do `/proc/stat`)
  `[11-rxperf-*]`:
  - **linha de base: 938 Mbit/s**, cerca de 22,5 mil IRQ/s. A cpu0 fica 96 % ocupada (51 % em softirq) porque ela trata
    o IRQ e também roda o iperf3; mesmo assim, chega a 938;
  - `-P 2`, RPS em `ff`, IRQ fixo na cpu4 ou na cpu7, iperf3 em `-A 7`, `rx-usecs` 64 ou 300: **todos dão 937–938**;
  - o padrão de coalescência é `rx-usecs 205`, com ring de 512/1024. `rx-usecs 0` não é aceito;
  - **não há cpufreq no mainline**: `/sys/devices/system/cpu/cpufreq/` não existe, então a CPU fica na frequência
    deixada pelo boot. Isso não limita a 1 Gbit/s.
- `lab/run.sh out eth eth` (duas rodadas de 30 s no mesmo boot, a primeira logo após o boot) `[12-eth2x-*]`:
  **TX 938 / RX 938** nas duas, com 0 erros. As métricas das duas rodadas estão em `12-eth2x-serial-metricas.txt`.
  Na época, o `run.sh` sobrescrevia o `teste-eth.txt`; isso foi corrigido.

**Conclusão:** o RX do mainline é igual ao do BSP (939) e passa a meta de 900. Os 843/872 da rodada anterior
não se repetiram em três medições. Causa provável, **não confirmada**: carga na VM, que também é o servidor iperf3
(builds do kernel rodavam ao mesmo tempo). Se o número cair de novo, rodar `rxperf` na hora e olhar a carga da VM.

Pendência separada, sem efeito na rede: falta suporte a cpufreq (DVFS) para o A733 no mainline. Fica para a
pesquisa (série upstream?), não para o PR #17.

## Correções pós-revisão do gerente (PR #17, 29/11/2026)

- `kernel_head` dos manifests e resultados desta pasta: o valor `6e4ec452c` tinha sido escrito à mão.
  O kernel testado é **`50c7f6258`** (patches 0001–0006 sobre a base B), guardado no branch
  `keep/tested-50c7f6258` de `../wt/work-b/linux`.
- A mensagem do patch 0005 foi reescrita (RX 938, fonte do strap: esquema v1.10 p18, R175/R176,
  e por que `rgmii-id` e não o `rgmii` do BSP). Só a mensagem mudou: a árvore do novo HEAD
  (`6330b60ee`) é idêntica à de `50c7f6258` (`git diff 50c7f6258 6330b60ee` vazio), então as medições
  continuam válidas. O strap continua lido só no esquema, não conferido na placa.
- `lab/testes/rxperf.sh` agora restaura o `rx-usecs` original no fim (antes ficava em 300).
