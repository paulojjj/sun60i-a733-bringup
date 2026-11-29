# 0001 — Organização do projeto e repositório

Data: 29/11/2026 · Decidido por: humano (paulojjj)

## Decisão

- Repositório `paulojjj/sun60i-a733-bringup`, **privado** por enquanto.
- Trabalho por agentes Claude Code com papéis separados (ver `CLAUDE.md`), gerente independente
  e gates humanos.
- Laboratório numa **VM Linux** (sem Mac envolvido) com runner self-hosted.
- Fila de patches sobre base fixa, não fork do kernel.
- Compilação pesada no runner self-hosted (minutos do Actions limitados em repo privado).

## Consequências

- Custo do Actions hospedado fica baixo (só checagens).
- A VM precisa ter CPU/disco para compilar o kernel (~20–30 GB livres recomendados).
- Tornar público é uma decisão futura (sugestão: M4).
