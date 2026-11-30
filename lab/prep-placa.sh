#!/bin/bash
# Uso (da VM): scp lab/prep-placa.sh root@PLACA: && ssh root@PLACA bash prep-placa.sh
# M0 Passo 2 — preparar a Cubie A7A (imagem Radxa rsdk-t8) para o lab. Roda como root na placa.
set -eu
ROOTUUID=f13326f3-786f-467d-996c-e1084dde7eca
# Sem initramfs o kernel não resolve root=UUID=; a entrada "teste" usa o PARTUUID (GPT).
ROOTPARTUUID=63042c4c-89ab-4bb4-8d9d-15119601e586
K=5.15.147-10-a733

echo "== backups"
cp -n /boot/extlinux/extlinux.conf /boot/extlinux/extlinux.conf.orig
cp -n /etc/default/u-boot /etc/default/u-boot.orig

echo "== 1. bloquear o Wi-Fi/BT AIC8800 (corrompe memória no 5.15 BSP; achado 0003)"
cat > /etc/modprobe.d/lab-sem-aic8800.conf <<'EOF'
# Lab sun60i-a733-bringup (achado 0003): o aic8800 USB causa corrupção de memória no boot.
blacklist aic8800_fdrv_usb
blacklist aic_load_fw_usb
blacklist aic_btusb_usb
install aic8800_fdrv_usb /bin/false
install aic_load_fw_usb /bin/false
install aic_btusb_usb /bin/false
EOF
systemctl mask rsetup-aic8800-reset@.service 2>/dev/null || true

echo "== 2. sem interface gráfica"
systemctl set-default multi-user.target
# display-manager.service aponta direto para sddm.service; só o mask desliga de verdade
systemctl mask sddm.service

echo "== 3. watchdog de hardware via systemd (religa sozinha se travar)"
mkdir -p /etc/systemd/system.conf.d
printf '[Manager]\nRuntimeWatchdogSec=15\nRebootWatchdogSec=2min\n' > /etc/systemd/system.conf.d/lab-watchdog.conf

echo "== 4. login automático de root na serial (ttyAS0 = BSP, ttyS0 = mainline)"
for t in ttyAS0 ttyS0; do
  mkdir -p /etc/systemd/system/serial-getty@$t.service.d
  printf '[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin root --keep-baud 115200,57600,38400,9600 %%I $TERM\n' \
    > /etc/systemd/system/serial-getty@$t.service.d/autologin.conf
  systemctl enable serial-getty@$t.service
done

echo "== 5. extlinux: menu com 'seguro' (1) e 'teste' (2); u-boot-update não sobrescreve mais"
sed -i 's/^#\?U_BOOT_UPDATE=.*/U_BOOT_UPDATE="false"/' /etc/default/u-boot
grep -q '^U_BOOT_UPDATE="false"' /etc/default/u-boot
cat > /boot/extlinux/extlinux.conf <<EOF
## Lab sun60i-a733-bringup (M0). Original em extlinux.conf.orig.
## Mantido à mão: U_BOOT_UPDATE="false" em /etc/default/u-boot.
menu title Cubie A7A
prompt 1
timeout 50
default seguro

label seguro
	menu label seguro: Radxa BSP $K
	linux /boot/vmlinuz-$K
	initrd /boot/initrd.img-$K
	fdtdir /usr/lib/linux-image-$K/
	append root=UUID=$ROOTUUID console=ttyAS0,115200n8 rootwait clk_ignore_unused mac_addr=\${mac} mac1_addr=\${mac1} loglevel=4 rw earlycon consoleblank=0 coherent_pool=2M irqchip.gicv3_pseudo_nmi=0 cgroup_enable=cpuset cgroup_memory=1 cgroup_enable=memory swapaccount=1 kasan=off module_blacklist=aic8800_fdrv,aic_load_fw,aic_btusb panic=10

label teste
	menu label teste: kernel em /boot/teste
	linux /boot/teste/Image
	fdt /boot/teste/sun60i-a733-cubie-a7a.dtb
	append root=PARTUUID=$ROOTPARTUUID rootwait rw console=ttyS0,115200 earlycon panic=10
EOF
mkdir -p /boot/teste

echo "== 6. pacotes"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
# bullseye-security pode dar 404 (Debian 11 fora de suporte): cai para a versão do bullseye/main
if ! apt-get install -y -q iperf3 ethtool; then
  v=$(apt-cache madison iperf3 | awk '/bullseye\/main/{print $3; exit}')
  apt-get install -y -q "iperf3=$v" "libiperf0=$v" ethtool
fi

echo "== 7. initramfs (se tiver módulo aic dentro)"
if lsinitramfs /boot/initrd.img-$K | grep -q aic; then update-initramfs -u -k $K; else echo "initramfs sem aic, não precisa"; fi

echo "== conferência"
cat /boot/extlinux/extlinux.conf
iperf3 --version | head -1; ethtool --version
systemctl get-default
echo PREP_OK
