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
