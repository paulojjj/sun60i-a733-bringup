# User guide: Debian 13 (trixie) on the Radxa Cubie A7A (mainline kernel)

**Status: skeleton / draft** (issue #57, DOD-DOC-01). It follows what the lab does today; it has not
yet been validated by a run that uses only this guide (DOD-BOOT-01; the lab script for that run is
`lab/boot01-from-guide.sh`). Open points are marked
`TODO (#N)`. Read `docs/limitations.md` first.

## 1. What you need

- Radxa Cubie A7A, microSD card (the lab uses a 64 GB card, finding 0013).
- USB-UART adapter at **3.3 V**, TX/RX crossed, 115200 baud (`lab/README.md`, `lab/lab.conf.example`).
- A Linux machine to build the kernel, with an aarch64 cross compiler (see `lab/README.md`). The
  scripts take its prefix from `CROSS_COMPILE`: `scripts/build.sh` defaults to
  `aarch64-linux-gnu-` (Debian/Ubuntu `gcc-aarch64-linux-gnu`), `scripts/build-aic8800.sh` to
  `aarch64-none-elf-` (the lab VM, Alpine, has only that one). Export the same prefix for both.
- Ethernet with DHCP (trixie uses NetworkManager).

## 2. Build the kernel

```sh
export CROSS_COMPILE=aarch64-linux-gnu-   # or aarch64-none-elf- (lab VM); see section 1
PROFILE=release scripts/build.sh          # artifacts in out/ (Image, dtbs/, modules.tar.gz, config, manifest.json)
```

`scripts/build.sh` clones the base of `base.conf` into `work/linux`, applies `series.txt`,
`patches/` and the profile's patches, and **deletes and re-creates `out/`** (`OUT=<dir>` picks
another directory). `KREL_SUFFIX=-rN` appends `-rN` to the kernel release (section 5). A CI build
of a release tag gets the tag as suffix when `KREL_SUFFIX` is unset: tag `trixie-rc4` gives
`7.4.0-rc6-a733bringup-trixie-rc4+` (#209).

**Fast build, for test kernels only** (not for a release; the script refuses it on a tag build):

```sh
ssh root@<board> lsmod > lsmod.txt        # on the board you will test, with everything you need in use
FAST=1 FAST_MODULES=lsmod.txt PROFILE=release scripts/build.sh
```

`FAST=1` leaves out the debug information. `FAST_MODULES` also leaves out every module that is not in
that list. The kernel release ends in `-fast` and `manifest.json` has `"fast": true`. A feature that was
not loaded when the list was made (nftables, overlayfs, a USB adapter...) is missing from this kernel, so
do not use it to say that something does not work.

Measured on the lab VM (2026-12-31, low priority, other jobs running, one build each, module list of a
Cubie A7A): without ccache 36 min for the normal build, 33 min with `FAST=1`, 16 min with `FAST_MODULES` too;
the last one takes 78 s when everything is in ccache. No kernel built this way was booted yet.

Profile `release` = the kernel tested on the board (`profiles/release/README.md`, PR #77). TODO (#52): tagged commit and toolchain to use for DOD-BOOT-01.

## 3. Make the card and install trixie

Card layout used by the lab (finding 0013): p1 Radxa `/config`, p2 ESP, p3 the official Radxa
Debian 11 image (BSP kernel, the **safe entry**), p4 Debian 13 trixie (20 GiB).

1. Write the official Radxa A733 image to the microSD and boot it (the safe kernel), and make U-Boot
   show the boot menu with the original entry as `seguro` and `default seguro` (`lab/README.md`,
   section 1, steps 1-2). The image needs SSH access as root (key in `/root/.ssh/authorized_keys`: it is copied
   to trixie, step 5), `python3`, and for step 3 `busybox-static`, `e2fsprogs` and `fdisk`.
2. Copy the mainline kernel to the board: `Image`, the DTB and `manifest.json` to `/boot/teste/`,
   the modules (`modules.tar.gz`) to `/lib/modules/<krel>/`. The lab does it from the build machine
   with `lab/deploy.sh out` (needs `lab/lab.conf`, see `lab/lab.conf.example`).
   TODO (#57): a user-facing step that does not need the lab scripts.
3. Shrink p3 to 10 GiB and create p4 (20 GiB; `P3_MIB`/`P4_MIB` change the sizes):
   `lab/resize-initrd.sh` on the board builds `/boot/resize/initrd.gz`. Then add this entry by hand
   to the end of p3's `/boot/extlinux/extlinux.conf` and boot it once from the menu (finding 0013,
   `0013-trixie-root/resize-serial.log`); it prints `RESIZE: DONE` and reboots by itself:

   ```
   label resize
   	menu label resize: shrink p3 to 10G, create p4 (one-shot, mainline + /boot/resize/initrd.gz)
   	linux /boot/teste/Image
   	fdt /boot/teste/sun60i-a733-cubie-a7a.dtb
   	initrd /boot/resize/initrd.gz
   	append rdinit=/init console=ttyS0,115200 earlycon panic=10
   ```

   Remove the `resize` entry afterwards (its init refuses to run when p4 exists, but do not leave it
   in the menu). On any error it stops at a shell on the serial console without touching the table.
4. Get debootstrap and the archive keyring from trixie (bullseye's are too old): download
   `debootstrap_*_all.deb` and `debian-archive-keyring_*_all.deb` from the trixie archive and
   unpack both with `dpkg -x <file> /root/trixie-tools/root` on the board (finding 0013, "How").
5. On the board, booted on the safe kernel: `lab/prep-trixie.sh --mkfs --release`. It formats p4,
   installs trixie with debootstrap (the kernel modules come from `/lib/modules/<krel>` of step 2),
   copies `/boot/teste` to `/boot/trixie` and appends the extlinux entry `trixie` to p3's
   `/boot/extlinux/extlinux.conf` (backup: `extlinux.conf.antes-trixie`). `default` is not changed.
   It also adds p3 to trixie's `/etc/fstab` at `/mnt/p3` (needed by section 5) and sets the time
   zone to `America/Sao_Paulo` (change it with `timedatectl set-timezone`).

   `--release` makes the user image. Without it you get the lab image, which logs root in on the
   serial console automatically and copies the lab's Wi-Fi profiles (the lab tools need that); do
   not use the lab image outside the lab. Other options (the lab uses them for the DOD-BOOT-01 run,
   `lab/boot01-from-guide.sh`): `--dev /dev/mmcblk0pN` installs on another partition and `--label
   NAME` names the entry and its kernel directory `/boot/NAME`.

Login: root by SSH key only (root's `/root/.ssh/authorized_keys` of the Radxa image is copied). root has no password, so the
serial console asks for one that does not exist yet: set it over SSH with `passwd` if you want console
login. Hostname `a7a-trixie`. `net.ifnames=0` keeps the names `eth0` and `wlan0`.

## 4. Boot menu

U-Boot reads `extlinux.conf` from p3 and shows a menu (`menu title` + `timeout`); type the entry
number at `Enter choice:` on the serial console (`lab/README.md`).

| Entry | What |
|---|---|
| `seguro` (default) | Radxa BSP kernel `5.15.147-10-a733`, Debian 11 on p3: the safe entry |
| `trixie` | Debian 13 on p4, kernel in `/boot/trixie` (installed by `prep-trixie.sh`); the copy is not updated by later kernels |
| `trixie-pkg` | most recently installed kernel `.deb` (section 5) |
| `trixie-pkg-prev` | the previous kernel `.deb` (fallback) |

Entry numbers depend on the card; check the menu on the serial console. TODO (#57): make `trixie`
(or `trixie-pkg`) the default for users.

## 5. Kernel update with `.deb` packages

Used by the lab for every release kernel since `-r1` (`lab/deploy-deb.sh`, `packaging/README.md`).

```sh
export CROSS_COMPILE=aarch64-linux-gnu-               # the same prefix for both builds (section 1)
KREL_SUFFIX=-r1 PROFILE=release scripts/build.sh      # new KREL_SUFFIX per build
scripts/build-aic8800.sh out                          # Wi-Fi/BT modules into out/aic8800/ (needs work/ of that build)
python3 scripts/mkdeb.py out out/deb                   # linux-image, a733-extlinux, aic8800-usb-modules
# copy them and Radxa's aic8800-firmware_*.deb to the board running trixie, then:
apt install ./linux-image-<krel>_*_arm64.deb ./a733-extlinux_*_all.deb \
    ./aic8800-usb-modules-<krel>_*_arm64.deb ./aic8800-firmware_*_all.deb
```

`build-aic8800.sh` refuses to run if `work/` holds another kernel release than `out/manifest.json`,
so run it right after `build.sh`. `mkdeb.py` makes the `aic8800-usb-modules` package only when
`out/aic8800/` exists. If apt says a package would be downgraded (e.g. reinstalling an older
`a733-extlinux` or `aic8800-firmware`), add `--allow-downgrades`; `lab/deploy-deb.sh` always does.

**Upgrading to a build with the same kernel release** (only trixie-rc2 → trixie-rc3, both
`7.4.0-rc6-a733bringup+`; from trixie-rc4 on every tag has its own kernel release, #209, so a new
release installs next to the old one and `apt remove linux-image-<old krel>` frees `/boot` later): `/boot` is FAT, which has no hard links, and dpkg fails with "unable to
make backup link of './boot/vmlinuz-...'" (finding 0037). Boot another kernel entry first (for example
`trixie-pkg-prev`), remove the old packages of that release, then install the new ones:

```sh
dpkg --purge aic8800-usb-modules-<krel> linux-image-<krel>
apt install ./linux-image-<krel>_*_arm64.deb ./aic8800-usb-modules-<krel>_*_arm64.deb ./a733-extlinux_*_all.deb
```

Also `build-aic8800.sh` now refuses a `work/` tree whose config differs from `out/manifest.json`
(`config_sha256`): without `MODVERSIONS` a module built against another config loads but misbehaves.

The kernel package depends on `a733-extlinux`, so apt configures the hook first, and the hook also
refreshes the menu when it is installed itself: the install order does not matter. The hook copies
each installed kernel to `/mnt/p3/boot/trixie-pkg/<krel>/` and rewrites only its own block at the end
of p3's `extlinux.conf`: `trixie-pkg` = the **newest build** (the package Version is the build
time; kernels without a package fall back to `sort -V` of the release) and `trixie-pkg-prev` = the next one (fallback). Other entries
and `default` are not touched. If p3 is not mounted on `/mnt/p3`, the hook only prints a warning
(apt does not fail) and the menu is NOT updated: mount p3 and run `a733-extlinux-update`.
Settings: `/etc/default/a733-extlinux`. The lab helper is `lab/deploy-deb.sh out/deb`: over SSH to
the trixie address of `lab/profiles/trixie.conf`, it checks that the board runs trixie with p3 on
`/mnt/p3`, copies the `.deb` files to `/root/a733-debs/`, runs
`apt-get install -y --allow-downgrades` and shows the diff of `extlinux.conf`.

Wi-Fi and Bluetooth after a kernel update: every kernel build has its own
`aic8800-usb-modules-<krel>` package (prebuilt, no DKMS; #61). Install it with the kernel.

## 6. Serial console

- 3.3 V UART, 115200 8N1. Mainline calls it `ttyS0`, the Radxa BSP kernel `ttyAS0`
  (`lab/README.md`). The `trixie` entry uses `console=ttyS0,115200 earlycon`.
- Example: `tio -b 115200 /dev/ttyUSB0`.
- TODO (#57): header pin numbers with the Radxa schematic reference.

## 7. Wi-Fi

The AIC8800 driver is not in mainline. It ships prebuilt for each kernel as
`aic8800-usb-modules-<krel>_*.deb` (`packaging/README.md`, #61); install it together with the
kernel `.deb` and Radxa's `aic8800-firmware` package. Lab check: `lab/testes/wifi-link.sh` (5 GHz,
IPv4) on every release kernel.

- **Antenna:** keep it away from the DRAM and SoC (finding 0008, `docs/limitations.md`). The lab
  position, photographed 2026-12-08: the flexible adhesive antenna hangs on its cable off the board
  edge, past the USB-C power connector, and is not stuck to the board
  ([photo 1](fontes-fotos/antena-1.jpg), [photo 2](fontes-fotos/antena-2.jpg)).
- **Country:** set the `country_code` module parameter of the driver for your country (finding
  0012; the driver default is `00`). Checked on the board with `BR` (`lab/testes/wifi-country.sh`):

  ```sh
  echo 'options aic8800_fdrv country_code=XX' > /etc/modprobe.d/aic8800-country.conf
  # reboot (reloading the driver by hand is not enough), then:
  iw reg get                                  # phy#0 shows country XX (DOD-WIFI-04)
  ```

  Without `country_code` the driver registers its own domain `00` (`iw reg get`: `phy#0
  (self-managed) country 00`, 2380–2520 and 5140–5980 MHz). It enables every 2.4 and 5 GHz channel at
  20 dBm and marks none of them DFS (radar detection), so it is not a world-safe setting: it is only
  the driver's build default. As a client it connects to any AP; the lab AP on channel 153 worked
  with both `00` and `BR`, at the same speed (finding 0031). With your country set, the channels,
  their power limits (for example 27–30 dBm with `BR`) and the DFS marks follow that country. Set it
  if you are going to run an access point or care about transmit power rules.

  Caveat (finding 0032): in our tests with `country_code=BR` the board did not find the AP's 5 GHz
  network on channel 144 (5720 MHz) and stayed unconnected for minutes; without a country it connected
  at once. Setting the country does not
  raise the transmit power either (the driver stays at 18 dBm). If your AP uses channel 144, leave
  `country_code` unset or move the AP to another channel.
- Connect: `nmcli device wifi connect <SSID> password <password>`.
- **AP on channel 144 (5720 MHz):** trixie's NetworkManager 1.52.1 does not know channel 144
  (fixed in NetworkManager 1.58, finding 0033). With the profile locked to 5 GHz
  (`802-11-wireless.band a`) it reports the network as not found. Leave the band unset; if the same
  SSID is also on 2.4 GHz and you want 5 GHz, lock the profile to the AP's 5 GHz BSSID instead:

  ```sh
  nmcli connection modify <name> 802-11-wireless.band "" 802-11-wireless.bssid <5GHz-BSSID>
  ```

## 8. Bluetooth

The same AIC8800 chip has Bluetooth, driven by `aic_btusb` from the `aic8800-usb-modules` package.
The image ships BlueZ (#61):

```sh
bluetoothctl power on
bluetoothctl --timeout 20 scan on
```

Lab check: `lab/testes/bt.sh` (controller, power, scan). Pairing is not tested yet (DOD-BT-01).

## 9. Watchdog and clock

- **Watchdog:** systemd feeds the SoC watchdog (`RuntimeWatchdogSec=15s` in
  `/etc/systemd/system.conf.d/10-a733-watchdog.conf`, #104). If the system hangs, the board resets
  by itself within about 15 s.
- **Clock:** the board's external RTC (HYM8563) is `/dev/rtc0` (#106). The lab board has no RTC
  battery, so the time comes from NTP after each power cut (`docs/limitations.md`).

## 10. Recovery

- If a trixie kernel does not boot: power-cycle, pick `trixie-pkg-prev` or `trixie` in the boot
  menu, or the safe entry `seguro` (BSP kernel on p3), which is the default.
- From `seguro`, p4 can be mounted and fixed (`mount /dev/mmcblk0p4 /mnt/trixie`), and p3's
  `extlinux.conf` edited (backups: `extlinux.conf.antes-trixie` from the install,
  `extlinux.conf.a733-extlinux.bak` from the last menu update).
- If the serial stays silent at power-on (no BOOT0), power-cycle again (#10).
- A hung system resets by itself through the watchdog (section 9).
