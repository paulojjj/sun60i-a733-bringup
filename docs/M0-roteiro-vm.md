# M0 — Roteiro para o agente da VM

Este roteiro é executado pelo agente Claude Code **na VM Linux** que tem o adaptador serial.
Atue no papel **lab** (`.claude/agents/lab.md`) e siga `CLAUDE.md`.

> Prompt sugerido para iniciar na VM:
> "Clone paulojjj/sun60i-a733-bringup, leia CLAUDE.md e execute docs/M0-roteiro-vm.md passo a
> passo. Pare e me pergunte em cada passo marcado **[HUMANO]**. Registre o que fez e as
> evidências em docs/achados/0003-m0-lab.md num branch t/m0-lab."

## Passo 1 — Serial

1. `ls -l /dev/ttyUSB*`, `dmesg | grep -i pl2303` → registre modelo e porta.
2. `sudo usermod -aG dialout $USER` (relogar se preciso).
3. Abra a captura: `tio -b 115200 --log --log-file logs/m0-boot1.log /dev/ttyUSB0`.
4. **[HUMANO]** ligue (ou religue) a placa com o cartão da imagem oficial da Radxa.
5. No log, confirme e anote:
   - aparece o menu do extlinux com `Enter choice:`? Quais números para cada entrada?
   - nome do console do kernel BSP (`console=ttyAS0`?) e o `root=` da entrada original;
   - usuário/senha padrão (Radxa costuma usar `radxa`/`radxa`) e o IP que a placa recebeu.

## Passo 2 — Preparar a placa (pela serial ou SSH, no kernel seguro)

Antes de mexer: `cp /boot/extlinux/extlinux.conf /boot/extlinux/extlinux.conf.orig`.

1. `sudo apt update && sudo apt install -y iperf3 ethtool`
2. Login automático de root em `ttyAS0` e `ttyS0` (ver `lab/README.md`, item 3).
3. Chave SSH da VM em `/root/.ssh/authorized_keys` da placa; teste `ssh root@<ip> true`.
4. Acrescente ao `extlinux.conf` o `menu title`, `timeout 50` e a entrada `teste` (modelo em
   `lab/README.md`, item 2), **mantendo a entrada original como padrão**. Use `console=ttyS0,115200`
   na entrada de teste e o mesmo `root=` da original. DTB: `sun60i-a733-cubie-a7a.dtb`.
5. Reinicie e confirme no log que o menu aparece e que a entrada padrão continua iniciando.

## Passo 3 — VM

1. Pacotes: ver `lab/README.md`, seção 2 (inclui `flex`, `bison`, `gcc-aarch64-linux-gnu`, `b4`, `tio`).
2. `cp lab/lab.conf.example lab/lab.conf` e preencha IP, entradas do menu, porta serial.
   Sem tomada inteligente ainda: deixe `POWER_*` vazios (o lab vai pedir ajuda para religar).
3. `iperf3 -s` como serviço.
4. `gh auth status` → se logado com permissão de admin no repo:
   - `scripts/setup-labels.sh`
   - **[HUMANO]** registrar o runner: em Settings → Actions → Runners → New self-hosted runner,
     ou `gh api -X POST repos/paulojjj/sun60i-a733-bringup/actions/runners/registration-token`
     e seguir o instalador com `--labels build,lab`. Instale como serviço.
5. **[HUMANO]** segredo `CLAUDE_CODE_OAUTH_TOKEN`: `claude setup-token` e
   `gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo paulojjj/sun60i-a733-bringup`.

## Passo 4 — Primeiro build

1. `scripts/build.sh` (base v7.2.7 + fila Armbian). Tempo e avisos vão para o achado.
2. Esperado: compila, mas **sem `sun60i-a733-cubie-a7a.dtb`** — o DTS da A7A ainda não existe
   (é a primeira tarefa do kernel-dev, com gate humano por causa dos reguladores).
3. Teste de fumaça possível desde já: nenhum. Não inicie a placa com o DTB da Orange Pi 4 Pro
   (reguladores diferentes → risco elétrico).

## Critério de saída do M0

- [ ] Log serial de um boot completo anexado; menu do extlinux funcionando com 2 entradas.
- [ ] SSH sem senha da VM para a placa; `iperf3` e `ethtool` instalados.
- [ ] `scripts/build.sh` compila na VM sem erro.
- [ ] Runner self-hosted online com rótulos `build` e `lab`; rótulos do repo criados.
- [ ] Segredo do Claude configurado; workflow "Agentes Claude" roda o coordenador manualmente.
- [ ] (Desejável) tomada inteligente configurada e `lab/power.sh cycle` funcionando.
