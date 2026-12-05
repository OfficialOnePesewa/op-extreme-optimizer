#!/usr/bin/env bash
ROOT_DIR="\( (cd " \)(dirname "$(readlink -f "$0")")/.." && pwd)"
. "$ROOT_DIR/lib/detect.sh"
op_banner
echo
op_show_system
echo
echo "📊 Extreme Tuning Status"
echo "🚦 Congestion    : $(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null)"
echo "📦 Qdisc         : $(sysctl -n net.core.default_qdisc 2>/dev/null)"
echo "📥 rmem_max      : $(sysctl -n net.core.rmem_max 2>/dev/null)"
echo "📤 wmem_max      : $(sysctl -n net.core.wmem_max 2>/dev/null)"
echo "🛡️  Watchdog      : $(systemctl is-active op-extreme-watchdog.timer 2>/dev/null || echo inactive)"
echo
echo "🛰️  BadVPN Status:"
op-badvpn status 2>/dev/null || echo "   (run: sudo op-badvpn install)"
