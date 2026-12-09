# 0021 — New milestone M6: Armbian edge image

- **Date:** 2026-12-09
- **Decided by:** the human, in the chat: "Acho que seria interessante gerar uma imagem que pudesse
  ser adotada pelo armbian" (2026-12-08) and "Também adicione M6" (2026-12-09), after the product
  role's proposal.

## Context

Armbian merged the Radxa Cubie A7A on 2026-12-07 (armbian/build #11572, by juanesf): community
board `config/boards/radxa-cubie-a7a.csc`, family `sun60iw2`, `edge` = mainline 7.3 with about 90
patches in `patch/kernel/archive/sun60iw2-7.3/`, Wi-Fi/BT through the `radxa-aic8800` extension.
The PR itself lists the DWC3 USB 2 hub / AIC8800 enumeration as still being validated. No
downloadable image was found (2026-12-08). Our project carries 121 patches on v7.4-rc6 and a test
battery (DoD) that the Armbian board does not have.

## Decision

Add milestone **M6 "Armbian edge image"** to the SPEC, after the trixie release, without replacing
it. The trixie DoD stays the reference and the test harness. M6 work:

1. A finding with a one-to-one comparison of our patches with `sun60iw2-7.x` (what they have, what
   we have, what is missing on each side), after searching their tree, open PRs and lore (global
   rule: search for an existing fix before sending).
2. Build the Armbian image (`./compile.sh` with `BOARD=radxa-cubie-a7a BRANCH=edge RELEASE=trixie`)
   on a second microSD card and run the REG-01 subset on it.
3. An armbian/build PR with our fixes that are missing there. Posting it is public: human gate
   (CLAUDE.md rule 2/4).
4. `Tested-by` on their PRs, with logs.

The product role adds the DoD area `DOD-ARM-*` (ARM-01 image passes the REG-01 subset, ARM-02 our
missing fixes in an armbian/build PR, ARM-03 Tested-by given).

## Consequences

- Items that would not be accepted as they are (LAB CPU PLL 0035/0036, the DWC3 `lab_bgr` /
  `lab_softrst` register pokes) stay out of the Armbian PR until they have an upstream path or are
  found to be solved by Armbian's own patches.
- A second microSD card is needed for step 2 (the lab card holds the safe kernel and trixie).
- Moving the board from `.csc` to `.conf` (standard support) needs a named board maintainer: a
  human commitment, not part of M6.
