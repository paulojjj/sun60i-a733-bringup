# Draft 0008 — Tested-by comment for radxa-pkg/aic8800 PR #106 (trace_printk)

Status: **DRAFT, NOT SENT.** Needs the human's review and express authorization (rule 4) before
anyone posts it. Channel: GitHub comment on https://github.com/radxa-pkg/aic8800/pull/106, posted from
the human's account. Evidence: finding 0034, issue #199.

---

Tested on a Radxa Cubie A7A (Allwinner A733, AIC8800D80 `a69c:8d81` on the onboard USB hub), Debian
13 with a mainline-based 7.4-rc6 kernel, driver built from tag `5.0+git20260123.5f7be68d-11`.

Without this patch, every boot prints the "trace_printk() being used ... This means that this is a
DEBUG kernel" banner when `aic8800_fdrv` loads, and `/sys/kernel/tracing/buffer_total_size_kb` is
11280. With the patch (same source, same build, only these three lines removed), in alternating boots
(2 with, 2 without):

- no banner, `buffer_total_size_kb` stays at 56 (not expanded);
- 9-14 MB more `MemAvailable` 90 s after boot;
- Wi-Fi associates as before (5 GHz, WPA2), no oops.

Tested-by: Paulo José Rolim Braga Filho <paulojjj@gmail.com>

---

Notes for the human:
- The e-mail in the Tested-by line is the one in your kernel sign-offs; remove it if you prefer the
  GitHub account alone.
- This is a comment, not a new patch: the fix is Pranav0-0Aggarwal's.
