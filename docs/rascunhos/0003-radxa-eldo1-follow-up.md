# Draft 0003 — follow-up on the Radxa forum about ELDO1 (VDD2L)

Status: **draft, not sent** (human gate: public post). Issue #64.
Channel: reply in https://forum.radxa.com/t/31924, to post 2 (`Winston`, 2026-12-07).

---

Thanks for the reply!

So 0.9 V is the nominal value and boot0 picks the real one from the DRAM parameters. On our
board (V1.10, 8 GB LPDDR5 at 1800 MHz) the PMIC ELDO1 register reads 0x17 = 1.075 V under the vendor kernel, which never sets it, so this is
the value boot0 programs.

Two follow-up questions, so that the mainline device tree does not fight with boot0:

1. Is 1.075 V the expected ELDO1 value for this board's LPDDR5, or is it board/part dependent?
2. Should the OS leave ELDO1 exactly as boot0 set it (always-on, no voltage change), as the
   vendor kernel does (it declares 0.5-1.5 V and never sets a value)?

If Radxa can confirm the LPDDR5 part number, that would help too.

Thanks!
