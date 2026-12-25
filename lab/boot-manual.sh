#!/bin/bash
# Recuperação: boot manual da imagem Radxa t8 pelo prompt do U-Boot (achado 0003).
# Uso: lab/boot-manual.sh logs/x.log [--no-interrupt]   (--no-interrupt se já está no prompt "=>")
# espera a placa ligar, interrompe o U-Boot, carrega o kernel
# e inicia com o Wi-Fi bloqueado no próprio kernel (module_blacklist) e sem SDDM.
set -u
[ "${LAB_BOARD:-a7a}" = a7a ] || { echo "ERROR: boot-manual.sh is for the A7A only" >&2; exit 1; }
LOG=${1:?uso: boot-safe.sh LOG [--no-interrupt]}
UB=$(dirname "$0")/uboot.py
K=5.15.147-10-a733
if [ "${2:-}" != "--no-interrupt" ]; then
  python3 "$UB" interrupt "$LOG" --timeout 3600 >/dev/null 2>&1 || { echo "FALHA interrupt"; exit 1; }
fi
START=$(wc -c < "$LOG")
python3 "$UB" cmd "$LOG" --timeout 30 -- \
  "mmc dev 0" "mmc rescan" "part list mmc 0" \
  "load mmc 0:3 \${kernel_addr_r} /boot/vmlinuz-$K" \
  "load mmc 0:3 \${fdt_addr_r} /usr/lib/linux-image-$K/allwinner/sun60i-a733-cubie-a7a.dtb" \
  "load mmc 0:3 \${ramdisk_addr_r} /boot/initrd.img-$K" \
  "setenv rdsize \${filesize}" \
  "setenv a1 root=UUID=f13326f3-786f-467d-996c-e1084dde7eca console=ttyAS0,115200n8 rootwait clk_ignore_unused" \
  "setenv a2 mac_addr=08:51:49:58:40:32 mac1_addr=08:51:49:58:40:33 loglevel=7 rw earlycon consoleblank=0" \
  "setenv a3 coherent_pool=2M irqchip.gicv3_pseudo_nmi=0 cgroup_enable=cpuset cgroup_memory=1 cgroup_enable=memory swapaccount=1 kasan=off" \
  "setenv a4 module_blacklist=aic8800_fdrv,aic_load_fw,aic_btusb systemd.mask=sddm.service systemd.unit=multi-user.target panic=10" \
  "setenv bootargs \${a1} \${a2} \${a3} \${a4}" \
  "printenv bootargs" >/dev/null 2>&1 || { echo "FALHA cmds"; exit 2; }
n=$(tail -c +$((START+1)) "$LOG" | grep -ac "bytes read in")
[ "$n" -ge 3 ] || { echo "FALHA: só $n de 3 loads"; exit 3; }
python3 "$UB" cmd "$LOG" --timeout 3 -- "booti \${kernel_addr_r} \${ramdisk_addr_r}:\${rdsize} \${fdt_addr_r}" >/dev/null 2>&1
python3 "$UB" watch "$LOG" --until 'login: |Kernel panic|Unable to handle|Modules linked in|Dropping to a shell' --timeout 240 >/dev/null 2>&1
rc=$?
# continua gravando mais 60 s para ver se fica estável
python3 "$UB" watch "$LOG" --until 'Kernel panic|Unable to handle|Modules linked in' --timeout 60 >/dev/null 2>&1
rc2=$?
echo "primeiro=$rc depois60s=$rc2 (0=casou regex, 6=timeout)"
