#!/usr/bin/env bash
# OP Extreme Optimizer - status | @OfficialOnePesewa
set -uo pipefail

echo "════════════════════════════════════════════════════"
echo "  🚀 OP EXTREME OPTIMIZER  ·  Status"
echo "════════════════════════════════════════════════════"
echo

KERNEL="$(uname -r)"
OS="\( (. /etc/os-release 2>/dev/null; echo " \){PRETTY_NAME:-Unknown}")"
echo "🖥️  OS            : $OS"
echo "🧠 Kernel        : $KERNEL"

CC="$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo unknown)"
QDISC="$(sysctl -n net.core.default_qdisc 2>/dev/null || echo unknown)"

if echo "$KERNEL" | grep -qi xanmod; then
  BBR_INFO="BBRv3 (XanMod)"
else
  BBR_INFO="BBR v1 (stock)"
fi

echo
echo "📊 Network Tuning"
echo "🚦 Congestion    : $CC → $BBR_INFO"
echo "📦 Default qdisc : $QDISC"
echo "📥 rmem_max      : $(sysctl -n net.core.rmem_max 2>/dev/null)"
echo "📤 wmem_max      : $(sysctl -n net.core.wmem_max 2>/dev/null)"
echo "🔁 retries2      : $(sysctl -n net.ipv4.tcp_retries2 2>/dev/null)"
echo "💓 keepalive     : $(sysctl -n net.ipv4.tcp_keepalive_time 2>/dev/null)s"

IF="$(ip -o -4 route show to default 2>/dev/null | awk '{print $5; exit}')"
echo
echo "🌐 Interface     : ${IF:-unknown}"
[ -n "$IF" ] && echo "🔀 Qdisc on iface: $(tc qdisc show dev "$IF" root 2>/dev/null | awk '{print $2}')"

echo
echo "🛡️  Watchdog      : $(systemctl is-active op-extreme-net.timer 2>/dev/null || echo inactive)"

echo
echo "🛰️  BadVPN"
for p in 7100 7200 7300; do
  if systemctl is-active --quiet "op-badvpn-udpgw@$p" 2>/dev/null; then
    echo "   ✅ 127.0.0.1:$p"
  else
    echo "   ❌ 127.0.0.1:$p"
  fi
done

echo
echo "════════════════════════════════════════════════════"
