# patches/

Nossos patches, aplicados com `git am` em ordem alfabética, depois das séries de `series.txt`.

- Nome: `NNNN-<slug>.patch` (ex.: `0001-arm64-dts-sun60i-a733-cubie-a7a-add-board.patch`).
- Gerados com `git format-patch` a partir de `work/linux`.
- Mensagem em inglês, estilo do kernel, com `Assisted-by:` e **sem** `Signed-off-by` de agente.
- Experimentos que não vão para upstream: prefixo `9xxx-exp-` e explicação no PR.
