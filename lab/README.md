# Lab

The lab is the Linux VM with a UART adapter per board and one smart plug, which powers the **A7Z** since
2026-12-25 (the A7A has no switchable power). Only the **lab** role uses these
scripts. This setup is the **M0** issue and needs human hands just once.

## 1. Prepare the board (once, manual)

1. Write an official Radxa A733 image to the microSD. This system is the **safe kernel**:
   it has working networking and is where the board always returns.
2. In `/boot/extlinux/extlinux.conf`, keep the original entry as the **first** one and add
   a test entry, making sure U-Boot shows the menu (`menu title` + `timeout`):

   ```
   menu title Cubie A7A
   timeout 50
   default seguro

   label seguro
       # (copy here the kernel/fdt/initrd/append lines of the original entry)

   label teste
       kernel /boot/teste/Image
       fdt /boot/teste/sun60i-a733-cubie-a7a.dtb
       append root=<SAME root= AS THE ORIGINAL ENTRY> rootwait console=ttyS0,115200 earlycon
   ```
   Check in the first boot's `serial.log` whether `Enter choice:` appears and which numbers U-Boot
   gives each entry. Adjust `SAFE_ENTRY` and `TEST_ENTRY` in `lab.conf`.
   The DTB name depends on the chosen base; adjust `DTB_NAME`.
3. Automatic root login on the serial (the lab needs a passwordless shell **only on the serial**).
   Radxa's BSP kernel calls the serial **`ttyAS0`**; the mainline kernel calls it **`ttyS0`**.
   Configure both:

   ```
   for t in ttyAS0 ttyS0; do
     mkdir -p /etc/systemd/system/serial-getty@$t.service.d
     printf '[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin root --keep-baud 115200,57600,38400,9600 %%I $TERM\n' \
       > /etc/systemd/system/serial-getty@$t.service.d/autologin.conf
     systemctl enable serial-getty@$t.service
   done
   ```
   Check the `console=` of the original entry to see the name used by the safe kernel.
4. Install on the board: `apt install iperf3 ethtool`.
5. Put the VM's public SSH key in the board's `/root/.ssh/authorized_keys`.

## 2. Prepare the VM

```
sudo apt install tio python3-serial iperf3 git build-essential bc bison flex libssl-dev \
     libelf-dev gcc-aarch64-linux-gnu device-tree-compiler python3-pip rsync
pipx install b4      # or: pip install --user b4
sudo usermod -aG dialout $USER     # access to /dev/ttyUSB0
cp lab/lab.conf.example lab/lab.conf   # and adjust
```

- Pass the USB-UART adapter to the VM (USB passthrough in the hypervisor) and check `/dev/ttyUSB0`.
- Keep `iperf3 -s` running as a service (`systemctl enable --now iperf3` or your own unit).
- Install the GitHub **self-hosted runner** (Settings → Actions → Runners → New self-hosted
  runner) with the labels `build` and `lab`.
- Ensure ~30 GB free for the kernel tree and the build.

## 3. Two boards: LAB_BOARD

`LAB_BOARD` selects the board; without it every script acts on the A7A.

| `LAB_BOARD` | Board | Configuration (not versioned) |
|---|---|---|
| `a7a` (default) | Cubie A7A | `lab/lab.conf` |
| `a7z` | Cubie A7Z | `lab/lab-a7z.conf` (from `lab-a7z.conf.example`) |

- An unknown board or a missing file is an error; there is no fallback to the A7A.
- Scripts that write to the board over SSH call `check_board` first: it compares the DT model (or,
  when the model does not name the board, the hostname) with `LAB_BOARD` and stops on a mismatch.
- The profiles (`trixie`, `armbian`) and the scripts tied to the A7A's partitions, menu entries or
  addresses refuse `LAB_BOARD=a7z`.
- `power-tuya.py` called directly ignores `LAB_BOARD`: it always switches the plug, that is, the A7Z.
- `console.py` and `uboot.py` do not check the board; they rely on `SERIAL_DEV`.
- `prep-*.sh` run on the board itself, are written for the A7A's card and do not check the board.

### Serial adapter: wiring and power cuts (both boards)

Wiring, from the schematics (A7Z V1.10 p. 14, A7A V1.10): header pin 8 is `CPUX-TX` (SoC PB9, output of the
board) and pin 10 is `CPUX-RX` (PB10, input). Pin 8 goes to the adapter's **input** and pin 10 to its
**output**. The labels of USB adapters are not consistent: some name the pin after the signal of the other
side. If the console is silent, check which adapter pin idles at 3.3 V: that one is the output. Do not
connect VCC.

Power cuts, finding 0003 (issue #10, with the A7Z case of 2026-12-25):

- The adapter's output idles at 3.3 V and probably keeps part of the board powered during a cut. The next start may
  then fail: on the A7A after a cut with Linux running, on the A7Z after a power-off (one recorded case). Hold it low
  (UART break) while the power is off.
- `console.py boot --power ...`, `console.py power` and `power.sh cycle` do that, with `POWER_OFF_CMD` and `POWER_ON_CMD`
  set in the board's configuration. If the adapter drops during the cut, the power still comes back, with a warning. `power.sh` refuses to cut the
  power if `SERIAL_DEV` is missing. Do not call `power-tuya.py off` directly.
- **No adapter in the VM: do not cut the power and do not power the board off.** The adapter may still be
  wired and powered by the host. Get it back first. `NO_SERIAL_ADAPTER=1` is only for an adapter that is
  physically disconnected.
- The A7Z's CH340 drops off the USB bus when the plug switches and sometimes does not come back to the VM.
  Remedy on the Proxmox host: delete and add the USB entry of the VM again (`qm set`). Prefer software reboots.

### Card layout of the A7Z

`a7z-layout-*.sh` and `a7z-format.sh` were used once, on 2026-12-25, to shrink the Radxa root (p3) to
10 GiB and add p4-p6 (10 GiB systems), p7 (`a7z-boot`, 2 GiB) and p8 (`a7z-data`, 8 GiB) on the board
itself. The checks refuse a card that already has the layout. Before a new run, make a backup and test the
core on an image with `a7z-layout-test.sh`. A power loss during the shrink can destroy the root.

- `a7z-layout-core.sh`: the change itself. It checks neither the board nor whether p3 is mounted (only
  `a7z-layout-initrd.sh` checks the model): never run it by hand on a live system. The rollback of the
  table was never exercised.
- `a7z-layout-initrd.sh`: builds the initramfs on the board; add its boot entry by hand, never as default.
- `a7z-format.sh`: formats p4-p8, only if empty. Its handling of an e2fsck failure changed after the run.

`a733-rev.sh` reads the chip revision and pad voltage registers (#230). It uses `/dev/mem`: human approval needed.

## 4. Usage

```
lab/power.sh cycle                       # power-cycles the board
lab/run.sh out boot                      # 1 test boot + basic checks
lab/run.sh --boots 20 out boot           # campaign of 20 boots (M2 gate)
lab/run.sh out boot eth                  # + Ethernet test (M3)
```

Kernel updates on trixie (DOD-KERN-03, #120), not part of the battery because step 2 removes a
kernel package:

```
lab/run.sh --profile trixie out kern-update  # menu entries + apt remove of the oldest kernel
lab/run-fallback.sh                          # boots trixie-pkg-prev once, checks uname -r
```

Logs end up in `logs/<date>-<sha>/` (not versioned; the workflow attaches them as an artifact).

## Lab Wi-Fi profile (board only, not in git)

The NetworkManager profile `casa` (with its credentials) lives only on the board, in
`/etc/NetworkManager/system-connections/` of p3; `prep-trixie.sh` copies it to p4. It is pinned to
5 GHz (`band=a`, 2026-12-07, #54): after a power cycle the lab AP rejected the 5 GHz association and
then band-steered the 2.4 GHz client away (`WNM: Disassociation Imminent`), which NetworkManager
reports as a wrong key and gives up. Recreate it with `band=a` if the board is reinstalled.
