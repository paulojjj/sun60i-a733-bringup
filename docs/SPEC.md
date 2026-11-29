# Especificação — sun60i-a733-bringup

Versão editável e com diagramas: https://claude.ai/artifact/G1RxrMffhC8Ap2tovTKuB2
Este arquivo é a cópia de referência para os agentes. Mudanças de meta são gate humano.

## 1. Objetivo e escopo

Rodar Debian sem interface gráfica na Radxa Cubie A7A sobre kernel mainline, corrigir os
bloqueios e enviar as correções à comunidade, com o mínimo de intervenção humana.

**Dentro:** kernel mainline (6.18.y ou 7.x) + séries do A733 em revisão + nossos patches;
Ethernet gigabit (P1); PCIe/NVMe (P2); estabilidade básica (boot, microSD, USB, temperatura,
reboot); patches, relatórios e `Tested-by:` para a comunidade.

**Fora:** GPU, NPU, vídeo, HDMI/DP, câmera; overclock ou tensões fora do padrão de fábrica;
gravar SPI/eMMC sem aprovação; drivers novos do zero (portar do BSP só com gate).

## 2. Critérios de sucesso (metas iniciais)

| Área | Critério | Como medir |
|---|---|---|
| Boot | 20/20 partidas a frio até o login | serial, `lab/testes/boot.sh` |
| Ethernet | link 1000 Mb/s full, sem flapping | `ethtool eth0`, `dmesg` |
| Ethernet | ≥ 900 Mbit/s em cada sentido | `iperf3` 60 s ida e volta |
| Ethernet | 0 erros / 0 quedas em 24 h de carga | `ethtool -S`, `ip -s link` |
| Estabilidade | 24 h sem travar, temperatura registrada | `uptime`, sonda térmica |
| NVMe | detectado em 20/20 boots | `lspci`, `nvme list` |
| NVMe | leitura/escrita sequenciais, 24 h sem erro | `fio`, `dmesg` |
| Upstream | patch enviado e respondido por mantenedor | link do lore |

## 3. Papéis

Ver `CLAUDE.md` e `.claude/agents/`. Humano: aprova gates, cuida do hardware, assina e envia.

## 4. Fluxo

`status:backlog → status:pronta → status:em-desenvolvimento → status:em-teste → status:em-revisao → status:concluida`

Rejeição do gerente volta para `em-desenvolvimento` com motivo. 3ª rejeição ou gate → `needs-human`.

## 5. Arquitetura

- **Repositório** (fonte da verdade): fila de patches sobre base fixa.
- **Build:** `scripts/build.sh`, no runner self-hosted da VM (repo privado: minutos do Actions
  limitados). Actions hospedado faz só checagens rápidas (`check.yml`).
- **Lab:** VM Linux com runner self-hosted, adaptador UART, tomada inteligente; a placa tem
  kernel seguro (BSP) como padrão e kernel de teste escolhido pela serial a cada teste.

## 6. Marcos

| Marco | Conteúdo | Gate de saída |
|---|---|---|
| M0 Infraestrutura | repo, CI, VM/runner, UART, tomada, agentes | lab instala e inicia sozinho um kernel vindo do pipeline |
| M1 Linha de base | logs BSP e mainline: dmesg, clk_summary, DT, rede | relatório aprovado pelo gerente |
| M2 Kernel próprio | nosso mainline compilado e iniciado pelo lab | 20/20 boots automáticos |
| M3 Ethernet | BSP × mainline (delays RGMII, clocks, PHY), patch, testes | critérios da Ethernet reproduzidos pelo gerente |
| M4 Comunidade | post no Armbian, `Tested-by`, nossa série | humano revisa, assina e envia |
| M5 PCIe/NVMe | investigação; porte do BSP só se aprovado | decisão humana de portar |

## 7. Upstream

Política do kernel para IA (Documentation/process/coding-assistants.rst): agentes não colocam
`Signed-off-by`; patches levam `Assisted-by:`; correção de bug exige reprodução; o humano envia.
Ordem: fórum do Armbian → mantenedor da série afetada → série própria (linux-sunxi,
linux-arm-kernel, destinatários do `get_maintainer.pl`).

## 8. Riscos principais

Tensão errada no PMIC (gate humano); placa travada sem ninguém (tomada + kernel seguro);
afirmação sem prova (regra de evidência + gerente); trabalho duplicado (pesquisador + post antes);
séries mudando de versão (base fixa + rebase planejado); consumo do plano Claude (teto de 3
tentativas por issue); exposição pelo runner (VM isolada, jobs só de PRs do próprio repo).

## 9. Decisões em aberto

- [x] Repositório `paulojjj/sun60i-a733-bringup`, privado por enquanto (29/11/2026).
- [ ] Host/hypervisor da VM Linux e como o adaptador UART chega até ela.
- [ ] Modelo da tomada inteligente ou relé USB.
- [ ] Base do kernel: proposta v7.2.7 + fila do Armbian PR #10712 (decisão 0002, aguardando merge).
- [ ] Manter ou ajustar as metas da seção 2.
- [ ] Orçamento semanal de uso do plano Claude.
- [ ] Quando tornar o repositório público (sugestão: M4).
