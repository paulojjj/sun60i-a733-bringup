# User guide: Debian 13 (trixie) on the Radxa Cubie A7A (mainline kernel)

**Status: skeleton / draft** (issue #57, DOD-DOC-01). It follows what the lab does today; it has not
yet been validated by a run that uses only this guide (DOD-BOOT-01). Open points are marked
`TODO (#N)`. Read `docs/limitations.md` first.

## 1. What you need

- Radxa Cubie A7A, microSD card (the lab uses a 64 GB card, finding 0013).
- USB-UART adapter at **3.3 V**, TX/RX crossed, 115200 baud (`lab/README.md`, `lab/lab.conf.example`).
- A Linux machine to build the kernel (cross toolchain, see `lab/README.md`).
- Ethernet with DHCP (trixie uses NetworkManager).

## 2. Build the kernel

```sh
PROFILE=release scripts/build.sh          # artifacts in out/ (Image, DTB, modules, manifest.json)
```

Profile `release` = the kernel tested on the board (`profiles/release/README.md`, PR #77). TODO (#52): tagged commit and toolchain to use for DOD-BOOT-01.

## 3. Make the card and install trixie

Card layout used by the lab (finding 0013): p1 Radxa `/config`, p2 ESP, p3 the official Radxa
Debian 11 image (BSP kernel, the **safe entry**), p4 Debian 13 trixie (20 GiB).

1. Write the official Radxa A733 image to the microSD and boot it (safe kernel, `lab/README.md`
   step 1).
2. Shrink p3 and create p4: `lab/resize-initrd.sh` on the board, then boot its `resize` entry once
   (it reboots by itself on success). See finding 0013, "How".
3. Copy the mainline kernel to `/boot/teste` (the lab does it with `lab/deploy.sh`).
   TODO (#57): a user-facing step that does not need the lab scripts.
4. On the board, booted on the safe kernel: `lab/prep-trixie.sh --mkfs`. It formats p4, installs
   trixie with debootstrap (debootstrap and keyring taken from trixie, bullseye's are too old) and
   appends the extlinux entry `trixie` to p3's `/boot/extlinux/extlinux.conf`
   (backup: `extlinux.conf.antes-trixie`). `default` is not changed.

   For a user image add `--release`: `lab/prep-trixie.sh --mkfs --release`. Without it you get the
   lab image, which logs root in on the serial console automatically (the lab tools need that);
   do not use the lab image outside the lab.

Login: root by SSH key only (the key of the Radxa image is copied). root has no password, so the
serial console asks for one that does not exist yet: set it over SSH with `passwd` if you want console
login. Hostname `a7a-trixie`. `net.ifnames=0` keeps the names `eth0` and `wlan0`.

## 4. Boot menu

U-Boot reads `extlinux.conf` from p3 and shows a menu (`menu title` + `timeout`); type the entry
number at `Enter choice:` on the serial console (`lab/README.md`).

| Entry | What |
|---|---|
| `seguro` (default) | Radxa BSP kernel `5.15.147-10-a733`, Debian 11 on p3: the safe entry |
| `trixie` | Debian 13 on p4, kernel in `/boot/trixie` (installed by `prep-trixie.sh`) |
| `trixie-pkg` | most recently installed kernel `.deb` (section 5, draft) |
| `trixie-pkg-prev` | the previous kernel `.deb` (fallback) |

Entry numbers depend on the card; check the menu on the serial console. TODO (#57): make `trixie`
(or `trixie-pkg`) the default for users.

## 5. Kernel update with `.deb` packages

Used by the lab for every release kernel since `-r1` (`lab/deploy-deb.sh`, `packaging/README.md`).

```sh
KREL_SUFFIX=-r1 PROFILE=release scripts/build.sh      # new KREL_SUFFIX per build
CROSS_COMPILE=aarch64-linux-gnu- scripts/build-aic8800.sh out   # Wi-Fi/BT modules; same compiler as build.sh
python3 scripts/mkdeb.py out out/deb                   # linux-image, a733-extlinux, aic8800-usb-modules
# copy them and Radxa's aic8800-firmware_*.deb to the board running trixie, then:
apt install ./linux-image-<krel>_*_arm64.deb ./a733-extlinux_*_all.deb \
    ./aic8800-usb-modules-<krel>_*_arm64.deb ./aic8800-firmware_*_all.deb
```

The kernel package depends on `a733-extlinux`, so apt configures the hook first, and the hook also
refreshes the menu when it is installed itself: the install order does not matter. The hook copies
each installed kernel to `/mnt/p3/boot/trixie-pkg/<krel>/` and rewrites only its own block at the end
of p3's `extlinux.conf`: `trixie-pkg` = the **newest build** (the package Version is the build
time; kernels without a package fall back to `sort -V` of the release) and `trixie-pkg-prev` = the next one (fallback). Other entries
and `default` are not touched. If p3 is not mounted on `/mnt/p3`, the hook only prints a warning
(apt does not fail) and the menu is NOT updated: mount p3 and run `a733-extlinux-update`.
Settings: `/etc/default/a733-extlinux`. The lab helper is `lab/deploy-deb.sh out/deb`.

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
- Connect: `nmcli device wifi connect <SSID> password <password>`.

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
  `extlinux.conf` edited (backup `extlinux.conf.antes-trixie` from the install).
- If the serial stays silent at power-on (no BOOT0), power-cycle again (#10).
- A hung system: TODO (DOD-STAB-06) systemd `RuntimeWatchdogSec` in the release image.
