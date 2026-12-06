# patches/

Our patches, applied with `git am` in alphabetical order, after the series in `series.txt`.

- Name: `NNNN-<slug>.patch` (e.g. `0001-arm64-dts-sun60i-a733-cubie-a7a-add-board.patch`).
- Generated with `git format-patch` from `work/linux`.
- Message in English, kernel style, with the human's `Signed-off-by` and `Assisted-by:`; agents never add a SoB in their own name.
- Experiments that are not going upstream: prefix `9xxx-exp-` and an explanation in the PR.
- Upstream state of every patch here and of every series in `series.txt`: `docs/upstream-state.md`.
