# Release candidate r10 runs (2026-12-09)

Kernel `7.4.0-rc6-a733bringup-r10+` (repo 6a329e3, branch t/155-serdes-100mhz), trixie package.

| criterion | log | result |
|---|---|---|
| DOD-BOOT-03 | `logs/20261209-140124-reboot-reboot` (`lab/run-reboot.sh --profile trixie reboot 20 out-r10`) | `reboot_ok PASS 20/20`, `boot0_first_try PASS`, `reboot_not_run 0`; `resultado.json` `pass: false` only from reboot 14's `kernel FAIL`, which names the right kernel (EXPECT_KREL lost on the serial command) |
| DOD-BOOT-04 | `logs/20261209-141258-reboot-poweroff` (`... poweroff 5 out-r10`) | `poweroff_ok PASS 5/5`; per-boot checks PASS on power-ons 2-5, power-on 1's check command was garbled on the serial line (did not run); no ext4 recovery after any power-down in `serial.log` |
| DOD-REG-01 | `logs/20261209-141731-6a329e39a779` (`lab/run.sh --profile trixie out-r10`) | `pass: true`, 18 tests, 1938 s |

Copies: `resultado.json`, `manifest.json`, RESULT/METRIC lines per run.
