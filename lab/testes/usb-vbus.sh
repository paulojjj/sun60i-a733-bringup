#!/bin/sh
# Roda NA PLACA. Teste do fragmento VBUS (issue #22, achado 0009): reguladores, pinos PL2/PM5,
# árvore USB e LEITURA (só leitura, dd para /dev/null) de cada disco USB.
echo "== uname"; uname -r
echo "== reguladores"; for r in /sys/class/regulator/regulator.*; do
	n=$(cat $r/name); case $n in *usb*|vcc-5v) echo "$n $(cat $r/state 2>/dev/null) users=$(cat $r/num_users)";; esac; done
echo "== pinos"; python3 -I - <<'PY'
import mmap, os
fd = os.open("/dev/mem", os.O_RDONLY | os.O_SYNC)
m = memoryview(mmap.mmap(fd, 0x1000, mmap.MAP_SHARED, mmap.PROT_READ, offset=0x07025000)).cast("I")
for nome, b, n in (("PL2", 0, 2), ("PM5", 1, 5)):
    o = b * 0x30
    print("PINO %s mux=%d dado=%d" % (nome, (m[(o + (n // 8) * 4) // 4] >> ((n % 8) * 4)) & 0xf, (m[(o + 0x10) // 4] >> n) & 1))
PY
echo "== dmesg usb/phy"; dmesg | grep -i -E 'ehci|ohci|usb-phy|4100400|4200000|vbus|usb [0-9-]+:.*(new|Product|Manufacturer)|sd[a-z]\]|scsi' | tail -40
echo "== lsusb"; lsusb; lsusb -t
echo "== discos"; lsblk -d -o NAME,TRAN,SIZE,MODEL 2>/dev/null
n=0
for d in /sys/block/sd*; do
	[ -e "$d" ] || continue; dev=/dev/$(basename $d); n=$((n + 1))
	vel=$(readlink -f $d/device | grep -o 'usb[0-9]*/[0-9-]*' | head -1)
	echo "-- $dev ($vel)"
	r=$(dd if=$dev of=/dev/null bs=1M count=128 iflag=direct 2>&1 | tail -1); echo "$r"
	echo "METRIC leitura_$(basename $d) $(echo "$r" | grep -o '[0-9.,]* [MG]B/s')"
done
echo "METRIC discos_usb $n"
[ $n -ge 2 ] && echo "RESULT usb_vbus PASS" || echo "RESULT usb_vbus FAIL ($n discos)"
