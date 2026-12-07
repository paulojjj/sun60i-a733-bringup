# Kernel packages (#53, DOD-KERN-03)

```sh
KREL_SUFFIX=-r1 PROFILE=release scripts/build.sh      # unique kernel release per build
python3 scripts/mkdeb.py out out/deb                   # linux-image-<krel>_<ver>_arm64.deb + a733-extlinux_<ver>_all.deb
lab/deploy-deb.sh out/deb                              # board running trixie: apt install of both
```

- `scripts/mkdeb.py` writes the `.deb` files directly (the lab VM has no dpkg). The kernel package
  ships `/boot/vmlinuz-<krel>`, `/boot/config-<krel>`, the DTBs in `/usr/lib/linux-image-<krel>/`,
  the modules in `/usr/lib/modules/<krel>/` and `manifest.json`/`patches.txt` in
  `/usr/share/doc/`. Its `postinst`/`postrm` run `depmod` and `/etc/kernel/{postinst,postrm}.d`
  (Debian convention).
- `a733-extlinux` installs that hook. U-Boot reads `extlinux.conf` from the Radxa root (p3, mounted
  on trixie at `/mnt/p3`), so the hook copies each installed a733 kernel to
  `/mnt/p3/boot/trixie-pkg/<krel>/` and rewrites only its marked block at the end of p3's
  `extlinux.conf`: `trixie-pkg` = newest build (package Version = build time, then `sort -V` of the release),
  `trixie-pkg-prev` = the next one
  (fallback). `default` and every other entry are left alone (existing entry numbers do not move).
  Settings: `/etc/default/a733-extlinux`.
- Every build with the same `LOCALVERSION` has the same kernel release, so a new package would
  replace the old one instead of installing beside it: use a new `KREL_SUFFIX` per release build.
- Offline test of the hook: `scripts/test-extlinux-hook.sh` (fake sysroot, board `extlinux.conf`
  fixture of 2026-12-07).

## Wi-Fi driver package (#61)

The AIC8800 USB Wi-Fi driver is not in mainline. Instead of DKMS on the board (needs a compiler
and a `linux-headers` package we do not build), it is built on the VM against the same kernel tree
and shipped prebuilt:

```sh
KREL_SUFFIX=-r1 PROFILE=release scripts/build.sh
scripts/build-aic8800.sh out          # -> out/aic8800/*.ko + info.txt (needs WORK = the build tree)
python3 scripts/mkdeb.py out out/deb  # also writes aic8800-usb-modules-<krel>_<version>_arm64.deb
```

- Source: `radxa-pkg/aic8800`, pinned tag (`AIC_TAG` in the script), its `debian/patches`, then
  `patches-lab/aic8800/`. Line endings are normalised to LF before patching (upstream mixes CRLF
  and LF).
- Modules go to `/usr/lib/modules/<krel>/updates/aic8800/`. The package depends on the exact
  `linux-image-<krel>` version and on Radxa's `aic8800-firmware` (the firmware is not
  redistributed here: no licence file in upstream's firmware directory). It conflicts with
  `aic8800-usb-dkms`.
- `lab/deploy-deb.sh` installs it too when it is in the same directory (and an
  `aic8800-firmware_*.deb`, if given).
