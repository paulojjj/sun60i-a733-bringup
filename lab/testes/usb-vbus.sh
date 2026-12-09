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
# Wait until the number of USB disks is stable (a slow stick may enumerate late, #147 review).
k=0; prev=-1; while [ $k -lt 15 ]; do c=$(ls -d /sys/block/sd* 2>/dev/null | wc -l)
	[ "$c" = "$prev" ] && [ "$c" -gt 0 ] && break; prev=$c; k=$((k + 1)); sleep 2; done
echo "== discos"; lsblk -d -o NAME,TRAN,SIZE,MODEL 2>/dev/null
n=0
for d in /sys/block/sd*; do
	[ -e "$d" ] || continue; dev=/dev/$(basename $d); n=$((n + 1))
	vel=$(readlink -f $d/device | grep -o 'usb[0-9]*/[0-9-]*' | head -1)
	echo "-- $dev ($vel)"
	# Negotiated link speed: sysfs "speed" of the USB device, Mbit/s.
	p=$(readlink -f $d/device); while [ "$p" != / ] && [ ! -f "$p/speed" ]; do p=$(dirname "$p"); done
	link=$(cat "$p/speed" 2>/dev/null || echo 0); link=${link%%.*}
	# Identify the device before the read (it may drop off the bus during it); names change when
	# the ports are re-enumerated (#147 review).
	echo "DEVICE $(basename $d) port=$(basename "$p") id=$(cat "$p/idVendor" 2>/dev/null):$(cat "$p/idProduct" 2>/dev/null)" \
		"serial=$(cat "$p/serial" 2>/dev/null || echo -) size_mb=$(( $(cat $d/size 2>/dev/null || echo 0) / 2048 ))" \
		"model=\"$(cat "$p/manufacturer" 2>/dev/null) $(cat "$p/product" 2>/dev/null)\" link=${link}M"
	r=$(dd if=$dev of=/dev/null bs=1M count=128 iflag=direct 2>&1 | tail -1); echo "$r"
	echo "METRIC leitura_$(basename $d) $(echo "$r" | grep -o '[0-9.,]* [MG]B/s')"
	# A read error (I/O error, device gone) is a failure, not just a missing metric (r10, 2026-12-09).
	echo "$r" | grep -q '[MG]B/s' && echo "RESULT usb_read_$(basename $d) PASS" || echo "RESULT usb_read_$(basename $d) FAIL $(echo "$r" | tail -c 80)"
	mbs=$(echo "$r" | awk '{for (i = 1; i < NF; i++) if ($(i+1) ~ /^[MG]B\/s$/) {v = $i; sub(",", ".", v); if ($(i+1) == "GB/s") v *= 1000; printf "%d", v}}')
	[ "$link" -ge 5000 ] && s3=$((s3 + 1))
	echo "METRIC usb_link_$(basename $d) $link Mbit/s"
	# DOD-USB-01 (decision 0020): the read speed is compared with the BSP run on the same device and
	# port (lab/run-seguro.sh usb-vbus), not with an absolute floor; recorded here as a metric only.
	echo "METRIC usb_speed_$(basename $d) ${mbs:-?} MB/s at ${link}M"
done
echo "METRIC discos_usb $n"
echo "METRIC usb_superspeed_links ${s3:-0}"
# Each of the USB_PORTS USB-A ports must give a disk (DOD-USB-01, decision 0020).
[ $n -ge "${USB_PORTS:-4}" ] && echo "RESULT usb_enumerate PASS $n disks" || echo "RESULT usb_enumerate FAIL ($n disks, want ${USB_PORTS:-4}: one stick per USB-A port)"
[ "${s3:-0}" -ge 1 ] && echo "RESULT usb3_link PASS ${s3} SuperSpeed" || echo "RESULT usb3_link FAIL (no disk at 5000M: put a USB 3 disk in the USB 3 port)"
