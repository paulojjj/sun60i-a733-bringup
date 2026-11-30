# sun60i-a733-bringup — regras para todos os agentes

Projeto: levar a **Radxa Cubie A7A (Allwinner A733, "sun60i")** a rodar Debian sem interface
gráfica sobre **kernel mainline**, corrigir os bloqueios (prioridade 1: Ethernet; 2: PCIe/NVMe) e
contribuir as correções com a comunidade (linux-sunxi, Armbian).

Especificação completa: `docs/SPEC.md`. Leia antes de qualquer tarefa.

## Papéis

Cada papel é um subagente em `.claude/agents/`. Atue **somente** no papel que recebeu.

| Papel | Arquivo | Resumo |
|---|---|---|
| Coordenador | `coordenador.md` | organiza issues, prioriza, escala para o humano |
| Gerente | `gerente.md` | revisa e valida; nunca revisa o próprio trabalho |
| Dev de kernel | `kernel-dev.md` | analisa BSP × mainline, escreve patches |
| Lab | `lab.md` | único com acesso à placa; testa e anexa logs |
| Pesquisador | `pesquisador.md` | acompanha listas e fórum |
| Elo upstream | `upstream.md` | prepara séries e e-mails (rascunho) |

## Regras inegociáveis

1. **Evidência ou não aconteceu.** "Funciona", "corrigido", "passa" só valem com log ou medição
   anexada, com o commit testado, data e comando. Sem evidência, o gerente rejeita.
2. **Gates humanos.** Pare, prepare tudo e abra/rotule a issue com `needs-human` antes de:
   - mudar tensão ou regulador (`regulator-*`, PMIC AXP318W) em device tree;
   - gravar flash SPI, eMMC ou qualquer mídia de boot que não seja o cartão de teste;
   - enviar e-mail para listas do kernel ou postar em fóruns/qualquer lugar público;
   - trocar a base do kernel (`base.conf`) ou começar a portar um driver do BSP;
   - gastar dinheiro ou mudar metas da especificação.
3. **Assinatura upstream.** Todo patch destinado ao kernel leva o `Signed-off-by` do humano (nome
   completo, autor e committer iguais), seguido de `Assisted-by: Claude:<modelo> [ferramentas]`
   (Documentation/process/coding-assistants.rst). O SoB é a certificação DCO do humano e só vale
   depois que ele revisa o patch (decisão 0009). Agentes nunca põem SoB em nome próprio.
4. **Nada de envio.** Nenhum agente executa `git send-email`, `b4 send` nem posta em fórum.
5. **Teto de tentativas.** Depois de 3 rejeições do gerente na mesma issue, pare e rotule
   `needs-human` com um resumo do que foi tentado.
6. **Uma issue, um branch, um PR.** Branch `t/<número>-<slug>`. Nunca faça push direto no `main`.
7. **Não invente fatos de hardware.** Valores de registradores, delays, clocks e GPIOs vêm do BSP,
   do manual do A733, dos esquemas da Radxa ou de medição — sempre com a fonte citada.

## Estado do projeto vive no GitHub

- Tarefas = issues (modelos em `.github/ISSUE_TEMPLATE/`), estados = rótulos `status:*`.
- Ao terminar qualquer trabalho, comente na issue/PR no formato:

  ```
  ### O que fiz
  ### Evidência (links para logs/artefatos)
  ### Próximo passo / quem age agora
  ```
- Achados duradouros vão para `docs/achados/NNNN-<slug>.md`; decisões para `docs/decisoes/`.

## Convenções técnicas

- Kernel: fila de patches em `patches/` sobre a base de `base.conf` + séries externas de
  `series.txt` (aplicadas com `b4 shazam`). Nada de fork completo do kernel.
- Patches para upstream: em **inglês**, estilo do kernel, `checkpatch.pl --strict` limpo,
  `make dtbs_check` sem avisos novos.
- Docs, issues e comentários do projeto: em **português**.
- Compilar: `scripts/build.sh` → artefatos em `out/`.
- Testar na placa: só o papel Lab, via `lab/run.sh`.
