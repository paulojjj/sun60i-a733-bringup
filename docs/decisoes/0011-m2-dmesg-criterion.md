# 0011 — M2 dmesg criterion: no GMAC/PHY errors and no unexplained errors

- **Date:** 2026-12-01
- **Decided by:** the human (gate "change the specification's goals", rule 2 of CLAUDE.md):
  "I approve", answering the manager's recommendation on issue #20.
- **Context:** finding 0012. The 20-boot campaign of the Phase 4 kernel had 7–14 err/crit lines per
  boot. None came from the GMAC; all came from the AIC8800 Wi-Fi driver, the LAB combo PHY probe
  deferral, or an SSD with a bad contact on hub port 2. The manager would not approve M2 on the
  literal "`dmesg_errors 0`".

## Decision

- The M2 boot criterion becomes: **every boot has `uname -r` of the tested kernel, link 1000/Full,
  no GMAC/PHY error lines and no unexplained error lines** (`dmesg_errors_unknown 0` in
  `lab/testes/boot.sh`).
- Known lines go in the allowlist of `lab/testes/boot.sh`, each with its source (a finding). A
  GMAC/stmmac/dwmac/eth line is never allowlisted. Adding an entry needs the manager's review.
- The raw `dmesg_errors` count keeps being reported, and the known errors keep being investigated
  (issue #20 follow-up).
