#!/bin/sh
# Runs ON THE BOARD (trixie). DOD-ETH-04: eth0 must keep the same MAC across boots. Without a MAC in
# the DT or from the boot loader, stmmac picks a random one at every probe (addr_assign_type 1);
# udev (MACAddressPolicy=persistent) replaces a random MAC by one derived from the machine-id.
# Prints both and fails while the address is still the random one. Across-boot identity is the
# 20-boot campaign (METRIC eth0_mac per boot).
r() { echo "RESULT $1 $2 ${3:-}"; }
k=$(dmesg | grep -oE 'device MAC address [0-9a-f:]{17}' | tail -1 | awk '{print $4}')
a=$(cat /sys/class/net/eth0/address); t=$(cat /sys/class/net/eth0/addr_assign_type)
echo "kernel probe MAC: ${k:-?}"; echo "eth0 now: $a addr_assign_type=$t (0 perm, 1 random, 3 set)"
udevadm test-builtin net_setup_link /sys/class/net/eth0 2>&1 | grep -iE 'MAC|policy|link file' | head -5
echo "METRIC eth0_mac $a"
case $t in 1) r eth_mac_stable FAIL "random MAC $a" ;; *) r eth_mac_stable PASS "$a (type $t)" ;; esac
