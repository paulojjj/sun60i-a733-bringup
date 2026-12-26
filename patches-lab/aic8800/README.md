# AIC8800 out-of-tree driver: local LAB patches

Applies to the AIC8800 5.0 USB driver source built for the mainline lab kernel
(`../wt/aic-f4/USB/driver_fw/drivers/aic8800/`, not a git tree). Apply from that directory:

```
patch -p1 < 0001-quiet-expected-log-errors.patch
make -C ../wt/f4 O=../build-f4 ARCH=arm64 CROSS_COMPILE=aarch64-none-elf- M=$PWD modules
aarch64-none-elf-strip --strip-debug <module>.ko   # otherwise modules.tar.gz grows to ~790 MB
```

- `0001-quiet-expected-log-errors.patch` (issue #20, finding 0012). It changes only log levels:
  - `aic_load_fw` declines the re-enumerated device with `-ENODEV` instead of `-1`, so the driver
    core logs it at debug level (`drivers/base/dd.c`). The binding behaviour is the same.
  - `aic_load_fw` stays quiet when the RX refill work finds the bus already down at disconnect.
  - `aic8800_fdrv` logs the self-managed regulatory banner with `wiphy_notice` instead of
    `wiphy_err`. It is printed when the regdomain was set **successfully**.

The BSP kernel uses Radxa's `aic8800-usb-dkms` package and is not affected.
- `0002-honour-country-code-parameter.patch` (DOD-WIFI-04). The driver copied its build default
  (`"00"`) over the `country_code` module parameter, so `options aic8800_fdrv country_code=XX` did
  nothing. With the patch the parameter selects the regulatory domain; without it the default stays
  `"00"` (no driver default, finding 0012).
- `0003-usb-drop-trace_printk-from-mgmt-tx-cfm.patch` (#199, finding 0034). Copy of radxa-pkg/aic8800
  PR #106 by Pranav0-0Aggarwal (open upstream): removes the unconditional `trace_printk()` in
  `rwnx_txdatacfm()`, which printed the "DEBUG kernel" banner on every boot and allocated ~11 MB of
  trace buffers. Drop it when Radxa merges PR #106 and `AIC_TAG` moves past it.
- `0004-usb-send-the-original-buffer-if-the-aligned-copy-fails.patch` (#232, finding 0042). If the `kmalloc()` of the
  aligned copy failed, the URB was filled with an uninitialised pointer. It now sends the original buffer. Found by
  reading the code, never seen to happen; tested with injected failures. The A7Z sets `align_param=64`, so there every TCP frame takes the copy. No
  pull request of radxa-pkg/aic8800 touches this code (60 newest checked on 2026-12-26).
- `0005-usb-free-unsent-tx-buffers-correctly.patch` (#232, finding 0042). When a frame is not sent, free the aligned copy too, and
  free the driver's own copy of `cfm` frames with `kfree()` instead of `dev_kfree_skb()`. Not fixed in Radxa's main
  (5.0+git20260123.5f7be68d-12), its open pull requests or shenmintao/aic8800d80 (6398556), checked on 2026-12-26.
