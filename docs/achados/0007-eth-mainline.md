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

- **RX entre 843 e 872 Mbit/s**, abaixo da meta de 900 do `eth.sh` (no BSP: 939). O TX está ok.
  - Hipóteses: o `rx-internal-delay-ps` (1800; o BSP usa 10 × 180 = 1800, então é o mesmo valor); uma possível falta de cpufreq no
    mainline (a CPU parada na frequência do boot); a mitigação de IRQ. Nenhuma foi testada ainda.
  - Primeiro passo barato: medir com `mpstat`/`top` durante o `iperf3 -R` para ver se a CPU satura.
- O `checkpatch` aponta `ethernet-phy-id7b74.4412` como não documentado. É um falso positivo conhecido: o padrão está em
  `ethernet-phy.yaml`. Confirmar com `make dtbs_check`.
- Bug do lab corrigido no caminho: o `eth.sh` lia `bits_per_second` com `-F': '`, mas o iperf3 3.9 usa TAB, e por isso
  sempre dava 0. Os números de "iperf 0" em logs anteriores devem ser ignorados.
