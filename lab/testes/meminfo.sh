#!/bin/sh
# Roda NA PLACA via lab/run-seguro.sh meminfo. Confere a RAM que o kernel enxerga (mem= aplicado?).
uname -r; tr ' ' '\n' < /proc/cmdline | grep -E '^mem=' || echo "(sem mem= na cmdline)"
free -m | sed -n 2p
grep -E 'System RAM' /proc/iomem
T=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo); echo "RESULT meminfo PASS MemTotal=${T}MB"
