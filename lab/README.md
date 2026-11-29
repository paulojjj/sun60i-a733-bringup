# Laboratório

O lab é a VM Linux com o adaptador UART e a tomada inteligente. Só o papel **lab** usa estes
scripts. Esta preparação é a issue do **M0** e precisa de mãos humanas uma única vez.

## 1. Preparar a placa (uma vez, manual)

1. Grave no microSD uma imagem oficial da Radxa para A733. Esse sistema é o **kernel seguro**:
   tem rede funcionando e é para onde a placa sempre volta.
2. No `/boot/extlinux/extlinux.conf`, mantenha a entrada original como **primeira** e acrescente
   uma entrada de teste, garantindo que o U-Boot mostre o menu (`menu title` + `timeout`):

   ```
   menu title Cubie A7A
   timeout 50
   default seguro

   label seguro
       # (copie aqui as linhas kernel/fdt/initrd/append da entrada original)

   label teste
       kernel /boot/teste/Image
       fdt /boot/teste/sun60i-a733-cubie-a7a.dtb
       append root=<MESMO root= DA ENTRADA ORIGINAL> rootwait console=ttyS0,115200 earlycon
   ```
   Confira no `serial.log` do primeiro boot se aparece `Enter choice:` e quais números o U-Boot
   dá a cada entrada. Ajuste `SAFE_ENTRY` e `TEST_ENTRY` em `lab.conf`.
   O nome do DTB depende da base escolhida; ajuste `DTB_NAME`.
3. Login automático de root na serial (o lab precisa de shell sem senha **só na serial**).
   O kernel BSP da Radxa chama a serial de **`ttyAS0`**; o kernel mainline, de **`ttyS0`**.
   Configure as duas:

   ```
   for t in ttyAS0 ttyS0; do
     mkdir -p /etc/systemd/system/serial-getty@$t.service.d
     printf '[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin root --keep-baud 115200,57600,38400,9600 %%I $TERM\n' \
       > /etc/systemd/system/serial-getty@$t.service.d/autologin.conf
     systemctl enable serial-getty@$t.service
   done
   ```
   Confira o `console=` da entrada original para ver o nome usado pelo kernel seguro.
4. Instale na placa: `apt install iperf3 ethtool`.
5. Coloque a chave SSH pública da VM em `/root/.ssh/authorized_keys` da placa.

## 2. Preparar a VM

```
sudo apt install tio python3-serial iperf3 git build-essential bc bison flex libssl-dev \
     libelf-dev gcc-aarch64-linux-gnu device-tree-compiler python3-pip rsync
pipx install b4      # ou: pip install --user b4
sudo usermod -aG dialout $USER     # acesso ao /dev/ttyUSB0
cp lab/lab.conf.example lab/lab.conf   # e ajuste
```

- Passe o adaptador USB-UART para a VM (passthrough USB do hypervisor) e confira `/dev/ttyUSB0`.
- Deixe `iperf3 -s` rodando como serviço (`systemctl enable --now iperf3` ou unidade própria).
- Instale o **runner self-hosted** do GitHub (Settings → Actions → Runners → New self-hosted
  runner) com os rótulos `build` e `lab`.
- Garanta ~30 GB livres para a árvore do kernel e a compilação.

## 3. Uso

```
lab/power.sh cycle                       # religa a placa
lab/run.sh out boot                      # 1 boot de teste + checagens básicas
lab/run.sh --boots 20 out boot           # campanha de 20 boots (gate do M2)
lab/run.sh out boot eth                  # + teste de Ethernet (M3)
```

Os logs ficam em `logs/<data>-<sha>/` (não versionados; o workflow os anexa como artefato).
