# M7 proposal: help sunxi/for-next (A733 / Cubie A7A upstream)

Status: PROPOSAL, needs human approval (spec goal change, human gate). Goal given by the human on 2026-12-13.
SPEC.md is not edited here. Base: v7.4-rc6 + sunxi/for-next c9700803; facts in `docs/upstream-state.md`.

## Goal
Make A733 / Cubie A7A support land upstream faster and better tested, by reviewing and testing
other people's series first, and sending our own patches only when no one else covers them.
Rules: kernel good practice (checkpatch --strict, dtbs_check, no new warnings, test on hardware),
community courtesy (no duplicates, ask authors before overlapping work, one e-mail at a time).

## Criteria (DOD-UP2-NN, all measured from lore links + lab evidence)
- DOD-UP2-01 (must): `Tested-by` (with test summary and kernel SHA) sent, with human authorization, on each pending series we run on the board: GMAC210 (Brunet), AXP318W v9, UART 8250_dw (Pedrosa), pinctrl IRQ banks v4 (Mazzini), USB3/PCIe (D'Silva). Target: >= 4 of 5 where the author has not already received one from us. Evidence: lore links + `resultado.json`.
- DOD-UP2-02 (must): 0 duplicate or overlapping patches sent. Every submission has a recorded search (maintainer tree, linux-next, mainline master, lore by Fixes/function/symptom) in the PR or cover notes.
- DOD-UP2-03 (must): for each local-only item (GMAC0 DT P0004/P0005, THS + SID, USB2 PHY reset order, HYM8563 rtc0) a written decision: send / hold for author / drop, with the owner contacted on-list when overlapping. Evidence: `docs/upstream-state.md` rows + issue links.
- DOD-UP2-04 (should): >= 2 of our patches sent upstream with human SoB, clean checkpatch and dtbs_check, and >= 1 accepted (Reviewed-by/applied) by a maintainer tree. Evidence: lore + tree commit.
- DOD-UP2-05 (should): every reviewer comment on our posts answered within 7 days (new version only after review+authorization). Evidence: thread links.
- DOD-UP2-06 (should): `upstream-state.md` rechecked at every new rc/for-next tip; patches already merged dropped from `series.txt` the same week.

## Ranked next steps
1. pesquisador: refresh `upstream-state.md` on the new base (merged/superseded/new versions; GMAC210 v4?). Courtesy: none needed (read-only). Gate: none.
2. lab + kernel-dev: run the existing regression on the current stack and prepare Tested-by reports for AXP318W v9, pinctrl IRQ v4, UART/binding v3 (we already carry them). Courtesy: read the thread first, do not repeat existing Tested-by. Gate: none until sending.
3. upstream: draft the Tested-by replies (plain-text, inline, trailer on its own line, proper Cc). Courtesy: reply on the author's thread only. Gate: human reviews each exact e-mail and authorizes it (rule 4).
4. kernel-dev + lab: test GMAC210 v3 (+ D'Silva v2 on top) on A7A Ethernet with our throughput/soak evidence; report results and the clock/reset findings. Courtesy: ask Jerome Brunet on-list whether our GMAC0 DT node (P0004/P0005) is wanted before posting it. Gate: human authorization of the e-mail.
5. lab + kernel-dev: test USB3/PCIe v1 (D'Silva) on the board, review the DT, send Reviewed-by/Tested-by or comments. Courtesy: review before sending anything of ours. Gate: authorization per e-mail.
6. kernel-dev + pesquisador: for USB2 PHY reset-order (finding 0021), THS/SID, HYM8563: run the full duplicate search against the maintainer trees, linux-next, master and lore; compare with the newest upstream driver, not only the BSP. Courtesy: if an equivalent exists, test it and send Tested-by instead. Gate: none (research).
7. upstream: prepare our own series (smallest and cleanest first, e.g. USB2 PHY fix, then THS/SID) with human SoB + `Assisted-by`, `Fixes:` where applicable; send as the next revision after the human reviews. Courtesy: Cc the sunxi maintainers, one series at a time. Gate: human SoB and express authorization of the exact e-mail (rules 3, 4).
8. human: approve M7 and DOD-UP2 (record in `docs/decisoes/`), authorize each e-mail, review SoB. Gate: spec goal change; also any base change (`base.conf`) or regulator/DT-voltage change stays gated (rule 2).

Never in scope: CPU PLL/OPP (lab-only until upstream has a clock model), posting to forums.
