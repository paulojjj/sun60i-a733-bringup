# Draft 0014 — radxa-docs: note about power cuts with a serial adapter connected

Status: **draft, not sent**. Target: `radxa-docs/docs`, pages `cubie/a7a/system-config/uart-debug` and
`cubie/a7z/system-config/uart-debug` (English and Chinese). Needs the human's authorization.

Checked on 2026-12-26: neither page mentions it; no issue found in `radxa-docs/docs` that reports it. Close, not the same:
forum topic 30350 (sensor TX on the RX pin of an A7A, boot hang, open). Our own Armbian report already mentions it.

Before sending: more trials on the A7Z (only 0 of 1 against 2 of 2 after a power-off; a cut with Linux running does not fail
there, 5 of 5), and a check that unplugging the adapter's TX wire also fixes the start.

Proposed text (after the VCC warning):

> If the board does not start after its power supply was removed and reconnected while the serial adapter
> stayed connected, disconnect the adapter's TXD wire (pin 10), power the board on again, then reconnect it. The adapter's
> TXD idles at 3.3 V and may keep part of the board powered while the supply is off.

> TX and RX are named from each side. Some adapters label their pins after the signal of the other device; if there is
> no output, check the adapter's documentation before swapping the two wires.

Evidence for the first note, A7A, power cut from running Linux: 0 of 7 starts with the adapter's TX idle, 8 of 8 with TX held low
(finding 0003). The rail that stays powered was not measured.
