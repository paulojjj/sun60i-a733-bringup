# [PATCH net] net: stmmac: service DMA channel status from the MAC IRQ in multi-MSI mode

**Sent on 2026-12-06** (Message-ID `<20261206201447.29596-1-paulojjj@gmail.com>`,
https://lore.kernel.org/r/20261206201447.29596-1-paulojjj@gmail.com) by the agent with the human's
express authorization for this e-mail (rule 4 of `CLAUDE.md`, decision 0013). Same content as
`patches/0007`, reviewed by the human on 2026-12-06, with the subject prefix `[PATCH net]` (it is a
fix for a regression in v7.1, so it targets the `net` tree).

Evidence: finding 0012, section "Root cause: MAC interrupt storm on RBU" and run M.

## Recipients (`scripts/get_maintainer.pl`, plus the author of the commit being fixed)

- To: Maxime Chevallier (stmmac maintainer), netdev
- Cc: Russell King (author of 1b9707e6f1a9), Andrew Lunn, David S. Miller, Eric Dumazet,
  Jakub Kicinski, Paolo Abeni, Maxime Coquelin, Alexandre Torgue, linux-stm32,
  linux-arm-kernel, linux-kernel, linux-sunxi (A733 context)

## Command (as used; any later revision needs a new review and authorization)

```
git send-email --suppress-cc=misc-by \
  --to="Maxime Chevallier <maxime.chevallier@bootlin.com>" \
  --to=netdev@vger.kernel.org \
  --cc="Russell King <linux@armlinux.org.uk>" \
  --cc="Andrew Lunn <andrew+netdev@lunn.ch>" \
  --cc="David S. Miller <davem@davemloft.net>" \
  --cc="Eric Dumazet <edumazet@kernel.org>" \
  --cc="Jakub Kicinski <kuba@kernel.org>" \
  --cc="Paolo Abeni <pabeni@redhat.com>" \
  --cc="Maxime Coquelin <mcoquelin.stm32@gmail.com>" \
  --cc="Alexandre Torgue <alexandre.torgue@foss.st.com>" \
  --cc=linux-stm32@st-md-mailman.stormreply.com \
  --cc=linux-arm-kernel@lists.infradead.org \
  --cc=linux-kernel@vger.kernel.org \
  --cc=linux-sunxi@lists.linux.dev \
  0001-net-stmmac-service-DMA-channel-status-from-the-MAC-IRQ.patch
```

Before sending: send it to yourself first (`git send-email --suppress-cc=all --to=<your address> 0001-*.patch`)
to check the encoding of the name in `From:`. `--suppress-cc=misc-by` keeps `git send-email` from
trying to Cc the `Assisted-by:` trailer, which is not an e-mail address. `git send-email` needs an SMTP setup (`sendemail.*` in git config).

After sending: put the lore link in issue #20 and in finding 0012 (DOD-UP-01/UP-03).
