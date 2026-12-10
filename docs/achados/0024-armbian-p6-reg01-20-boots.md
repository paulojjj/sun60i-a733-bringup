# 0024 — Armbian edge on p6: REG-01 battery and 20 cold boots (DOD-ARM-01)

Date: 2026-12-09. Image and boot path as in finding 0023 (armbian/build
91816c9884c363748a648c9d5695afb26e9f7c49, kernel `7.3.8-edge-sun60iw2`, root on card p6, vendor
U-Boot, extlinux entry `armbian`). Evidence: `docs/achados/dados-0024/`.
Board returned to the safe kernel (5.15.147-10-a733, `default seguro`) after each run.
Packages added on p6 only: iperf3 and friends (`prep-apt.log`).

## 20 cold boots (`boots20/`, `boots20-run.log`)
- 20/20 boots reached the kernel and login, `returned_to_safe: true`.
- Ethernet link and Wi-Fi link checks passed on every boot.
- Every boot failed only the `dmesg_unknown` check (allowlist made for our kernel). Counts
  per 2 check files per boot (40 files):
  - 40 `sd 0:0:0:0: [sda] Asking for cache data failed` (USB3 SD600Q SSD; 20/20 boots);
  - 38 x3 `sun4i-tcon 5730000.lcd-controller: Couldn't get the TCON channel 1 clock` /
    `Couldn't init our TCON clocks` / `sun4i-drm display-engine: Couldn't bind all pipelines
    components` (19/20 boots; Armbian enables DRM, our release does not).
- `manifest_match` FAIL once: expected, the board runs Armbian's kernel, not our build.

## REG-01 battery (`reg01/resultado.json`)
| Test | Result | Note |
|---|---|---|
| eth, link, mac, bt, wifi-link, usb-vbus, memtester, cpu-ratio | pass | |
| boot | fail | `dmesg_unknown` 4: the SSD and TCON lines above |
| cpufreq | fail | no cpufreq policies in Armbian edge (expected, see 0023) |
| rtc | fail | `rtc0` is `sun6i-rtc 7090000.rtc`, not hym8563 (rtc0 ordering differs from our DT/config) |
| ths | fail | `lm-sensors` not installed in the image (test tool missing, not a kernel fault) |
| watchdog | fail | `RuntimeWatchdogUSec=0` (Armbian does not enable the systemd watchdog); the kernel watchdog itself was fed 20 s without reset |
| manifest | fail | expected: not our kernel |

## Read
- DOD-ARM-01 boot requirement (20 cold boots) is met with the vendor U-Boot; the full image
  with Armbian's own U-Boot/TF-A still needs a second card (human gate).
- Battery failures are configuration or test-tool gaps, not crashes: rtc0 naming, systemd
  watchdog off, no lm-sensors, no cpufreq, DRM/TCON clock errors. Inputs for ARM-02.
