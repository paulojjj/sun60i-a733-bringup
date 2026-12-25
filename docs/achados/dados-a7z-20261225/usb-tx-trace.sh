T=/sys/kernel/tracing; cd $T; echo 0 > tracing_on; echo nop > current_tracer; echo > trace; echo 16384 > buffer_size_kb
echo 'p:sub usb_submit_urb urb=%x0' > kprobe_events
echo 'p:txc aic8800_fdrv:aicwf_usb_tx_complete urb=%x0 dma=+104(%x0):x64 len=+136(%x0):u32' >> kprobe_events
echo 'p:eirq ehci_irq' >> kprobe_events
echo 'p:tsq tcp_tsq_handler' >> kprobe_events
echo 1 > events/kprobes/enable; echo 1 > events/net/net_dev_start_xmit/enable; echo 1 > events/net/netif_receive_skb/enable
echo 1 > tracing_on; sleep 0.4; echo 0 > tracing_on
echo 0 > events/net/net_dev_start_xmit/enable; echo 0 > events/net/netif_receive_skb/enable; echo 0 > events/kprobes/enable
cat trace > /tmp/trace.txt; echo > trace; echo > kprobe_events; echo 1408 > buffer_size_kb; echo 1 > tracing_on; wc -l < /tmp/trace.txt; gzip -f /tmp/trace.txt
