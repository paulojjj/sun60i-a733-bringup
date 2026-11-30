# M0 — Runbook for the VM agent

This runbook is executed by the Claude Code agent **on the Linux VM** that has the serial adapter.
Act in the **lab** role (`.claude/agents/lab.md`) and follow `CLAUDE.md`.

> Suggested prompt to start on the VM:
> "Clone paulojjj/sun60i-a733-bringup, read CLAUDE.md and execute docs/M0-roteiro-vm.md step by
> step. Stop and ask me at every step marked **[HUMAN]**. Record what you did and the evidence in
> docs/achados/0003-m0-lab.md on a branch t/m0-lab."

## Step 1 — Serial

1. `ls -l /dev/ttyUSB*`, `dmesg | grep -i pl2303` → record the model and port.
2. `sudo usermod -aG dialout $USER` (log in again if needed).
3. Open the capture: `tio -b 115200 --log --log-file logs/m0-boot1.log /dev/ttyUSB0`.
4. **[HUMAN]** power on (or power-cycle) the board with the card holding the official Radxa image.
5. In the log, confirm and note:
   - does the extlinux menu with `Enter choice:` appear? Which numbers for each entry?
   - name of the BSP kernel console (`console=ttyAS0`?) and the `root=` of the original entry;
   - default user/password (Radxa usually uses `radxa`/`radxa`) and the IP the board got.

## Step 2 — Prepare the board (over serial or SSH, on the safe kernel)

Before touching anything: `cp /boot/extlinux/extlinux.conf /boot/extlinux/extlinux.conf.orig`.

1. `sudo apt update && sudo apt install -y iperf3 ethtool`
2. Automatic root login on `ttyAS0` and `ttyS0` (see `lab/README.md`, item 3).
3. The VM's SSH key in the board's `/root/.ssh/authorized_keys`; test `ssh root@<ip> true`.
4. Add to `extlinux.conf` the `menu title`, `timeout 50` and the `teste` entry (template in
   `lab/README.md`, item 2), **keeping the original entry as default**. Use `console=ttyS0,115200`
   in the test entry and the same `root=` as the original. DTB: `sun60i-a733-cubie-a7a.dtb`.
5. Reboot and confirm in the log that the menu appears and that the default entry still boots.

## Step 3 — VM

1. Packages: see `lab/README.md`, section 2 (includes `flex`, `bison`, `gcc-aarch64-linux-gnu`, `b4`, `tio`).
2. `cp lab/lab.conf.example lab/lab.conf` and fill in the IP, menu entries, serial port.
   No smart plug yet: leave `POWER_*` empty (the lab will ask for help to power-cycle).
3. `iperf3 -s` as a service.
4. `gh auth status` → if logged in with admin permission on the repo:
   - `scripts/setup-labels.sh`
   - **[HUMAN]** register the runner: in Settings → Actions → Runners → New self-hosted runner,
     or `gh api -X POST repos/paulojjj/sun60i-a733-bringup/actions/runners/registration-token`
     and follow the installer with `--labels build,lab`. Install it as a service.
5. **[HUMAN]** secret `CLAUDE_CODE_OAUTH_TOKEN`: `claude setup-token` and
   `gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo paulojjj/sun60i-a733-bringup`.

## Step 4 — First build

1. `scripts/build.sh` (base v7.2.7 + Armbian queue). Time and warnings go into the finding.
2. Expected: it builds, but **without `sun60i-a733-cubie-a7a.dtb`** — the A7A DTS does not exist
   yet (it is the kernel-dev's first task, with a human gate because of the regulators).
3. Smoke test possible right now: none. Do not boot the board with the Orange Pi 4 Pro DTB
   (different regulators → electrical risk).

## M0 exit criteria

- [ ] Serial log of a complete boot attached; extlinux menu working with 2 entries.
- [ ] Passwordless SSH from the VM to the board; `iperf3` and `ethtool` installed.
- [ ] `scripts/build.sh` builds on the VM without errors.
- [ ] Self-hosted runner online with labels `build` and `lab`; repo labels created.
- [ ] Claude secret configured; the "Agentes Claude" workflow runs the coordinator manually.
- [ ] (Desirable) smart plug configured and `lab/power.sh cycle` working.
