#!/bin/bash
# On the board: 4 x (tx, rx, bidir), 4 s each.
p(){ awk '/receiver/{printf "%s ",$(NF-2)=="Mbits/sec"?$(NF-3):($(NF-1)=="Mbits/sec"?$(NF-2):$7)}'; }
for i in 1 2 3 4; do echo "ETHREP $i tx $(iperf3 -c 10.1.91.11 -t 4 -f m|p) rx $(iperf3 -c 10.1.91.11 -t 4 -f m -R|p) bidir $(iperf3 -c 10.1.91.11 -t 4 -f m --bidir|p)"; done
