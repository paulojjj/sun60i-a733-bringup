# 0005 — Wi-Fi: kernel mainline de diagnóstico com KASAN, USB e driver aic8800 fora da árvore

- Data: 30/11/2026
- Quem decidiu: o humano, na conversa do issue #21 ("1"), entre quatro caminhos propostos no achado 0008.
- Gate liberado: compilar o driver AIC8800 da Radxa (fora da árvore) contra o nosso kernel mainline.
  O gate é o de "começar a portar um driver do BSP" (CLAUDE.md, regra 2).

## Contexto

O achado 0008 mostrou que o driver aic8800 (4.0 e 5.0) corrompe a memória no kernel BSP 5.15, mas
**só quando o rádio opera**. O BSP não tem como achar o culpado: o KASAN dele é HW_TAGS, que precisa
de MTE, e o A733 não tem MTE. Ele também não tem KFENCE nem SLUB_DEBUG.

## Decisão

Montar um kernel **de diagnóstico** (não substitui a base B nem vai para upstream):

- worktree `../wt/wifi-k`, branch `wifi/kasan-usb`, sobre a base B testada (`6330b60ee`);
- séries do Alastair D'Silva: PCIe + Combo PHY (20261125062948.1234677), USB 3.0
  (20261127073231.1776847, **sem** o patch 7/11, o modo USB3 do Combo PHY, que não aplica sobre
  a série de PCIe que temos) e USB 2.0 host (20261127100808.2292229). Os patches das OrangePi e
  os trechos só de documentação que não aplicam ficam de fora;
- nó `pck600` (pré-requisito não publicado): `reg` do DT do BSP (`pck-600@7060000`, 0xb000) e
  clock `CLK_BUS_R_PPU`, o único gate PPU do r_ccu mainline, no mesmo padrão do A523;
- DTS da placa (LAB-ONLY): DWC3 em host **high-speed** só com o PHY USB 2.0. O Wi-Fi é um
  dispositivo USB 2.0 atrás do hub da placa (BSP: `usb 1-1.4 ... using xhci-hcd`). **Sem**
  regulador de VBUS (`usb1-vbus`, PM5 no BSP): mexer em `regulator-*` continua sendo gate. Se o
  hub não aparecer sem ele, pedimos o gate;
- configuração `config/lab-wifi-kasan.config.lab`: KASAN_GENERIC inline, KFENCE, SLUB_DEBUG,
  DEBUG_LIST, USB DWC3/xHCI e PHYs. A extensão `.lab` faz o `build.sh` padrão ignorar o arquivo;
- driver `aic8800-usb` 5.0+git20260123-11 (fonte do `.deb` da Radxa), compilado fora da árvore
  contra o `../wt/build-wifi`.

## Limites

- O KASAN pega escrita indevida feita **pela CPU**. Corrupção por **DMA** (o controlador USB
  escrevendo num buffer já liberado) não aparece no KASAN. Se nada aparecer e a corrupção
  continuar, isso pesa a favor de DMA ou de problema elétrico.
- O kernel de teste em `/boot/teste` é substituído por este. Para voltar à base B validada,
  basta reinstalar `out/` (`lab/deploy.sh out`).

## Nota (30/11/2026, revisão do PR #23)

O DTS LAB liga o nó `serdes@6c00000` com `serdes1v8-supply = <&reg_cldo5>`. Isso só declara o
consumidor de uma trilha que já existe; a tensão do cldo5 não muda (achado 0009: 37 trilhas com a
mesma tensão do BSP).
