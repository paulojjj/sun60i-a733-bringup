#!/bin/sh
# Runs ON THE BOARD (#60 experiment, runtime knobs only): iperf3 --bidir as-is, then with the
# BSP-like settings: eth0 rx IRQ on cpu7 (big core), rx-usecs 1575, rx ring 512.
SRV=${IPERF_SERVER:-10.1.50.102}; T=${T:-300}
show() { grep -E 'eth0' /proc/interrupts | tr -s ' ' | cut -c1-110
         ethtool -c eth0 | grep -E '^rx-usecs:|^rx-frames:'; ethtool -g eth0 | tail -n 6 | grep -E '^(RX|TX):' | tr '\n' ' '; echo
         for i in $(awk -F: '/eth0:/ {gsub(/ /, "", $1); print $1}' /proc/interrupts); do echo "irq $i $(cat /proc/irq/$i/smp_affinity_list) $(awk -v i="$i:" '$1 == i {print $NF}' /proc/interrupts)"; done; }
bid() { iperf3 -c "$SRV" --bidir -t "$T" -f m 2>&1 | grep -E 'receiver' | tr -s ' '; }
echo "== $(uname -r) nproc=$(nproc) irqbalance=$(pgrep -c irqbalance)"
echo "== A: as booted"; show; bid
RX=$(awk -F: '/eth0:rx-0/ {gsub(/ /, "", $1); print $1}' /proc/interrupts)
echo 7 > /proc/irq/"$RX"/smp_affinity_list; ethtool -C eth0 rx-usecs 1575; ethtool -G eth0 rx 512 2>&1
sleep 5
echo "== B: rx irq $RX on cpu7, rx-usecs 1575, rx ring 512"; show; bid
echo "== B counters"; ethtool -S eth0 | grep -E 'rx_buf_unav_irq|rx_process_stopped|fatal_bus|normal_irq_n|rx_normal_irq|tx_normal_irq' | tr -s ' '
echo RX_AFFINITY_DONE
