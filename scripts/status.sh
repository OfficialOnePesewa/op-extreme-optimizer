#!/usr/bin/env bash
# OP Extreme Optimizer - status | @OfficialOnePesewa
echo "=== Kernel ==="
for k in net.ipv4.tcp_congestion_control net.core.default_qdisc \
         net.core.rmem_max net.core.wmem_max net.ipv4.tcp_notsent_lowat \
         net.ipv4.tcp_mtu_probing net.ipv4.tcp_fastopen; do
  printf '%-38s %s\n' "$k" "$(sysctl -n "$k" 2>/dev/null)"
done

IF="$(ip -o -4 route show to default 2>/dev/null | awk '{print $5; exit}')"
echo; echo "=== Interface: ${IF:-unknown} ==="
tc qdisc show dev "$IF" 2>/dev/null | head -1
printf 'TCP MSS rule: '
iptables -t mangle -S FORWARD 2>/dev/null | grep -o 'set-mss [0-9]*' | head -1 || true
echo
[ -f /etc/op-extreme.conf ] && { echo "Custom settings:"; cat /etc/op-extreme.conf; }

echo; echo "=== BadVPN UDPGW ==="
for p in 7100 7200 7300; do
  printf '127.0.0.1:%s  %s\n' "$p" "$(systemctl is-active "op-badvpn-udpgw@$p" 2>/dev/null)"
done

echo; echo "=== VPN services detected ==="
systemctl list-units --type=service --state=running --no-legend 2>/dev/null \
  | grep -Ei 'zivpn|udp-custom|udpcustom|hysteria' | awk '{print $1}' || true
