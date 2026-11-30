# 0009 — Signed-off-by do humano nos patches upstream

- **Data:** 30/11/2026, ~19h45
- **Quem decidiu:** humano: "Pode sempre colocar o Signed-off-by."
- **Contexto:** a regra 3 do CLAUDE.md diz que agentes não adicionam `Signed-off-by`.

## O que foi decidido

- Exceção permanente à regra 3: todo patch destinado ao kernel leva o `Signed-off-by` do humano
  (nome completo), logo antes do `Assisted-by: Claude:<modelo> [ferramentas]`, com autor e
  committer iguais.
- O SoB é a certificação DCO do humano: só vale depois que ele revisa o patch.
- O envio continua sendo gate humano (regra 4 não muda).

## Pendência

Atualizar a regra 3 do CLAUDE.md para refletir esta exceção (decisão do humano).
