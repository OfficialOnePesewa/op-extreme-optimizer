#!/usr/bin/env bash
SYSCTL_FILE="/etc/sysctl.d/99-op-extreme.conf"
TUNE_BIN="/usr/local/sbin/op-extreme-qdisc"
[ -f "$SYSCTL_FILE" ] || exit 0
CC=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null)
[ "$CC" = "bbr" ] || sysctl -p "$SYSCTL_FILE" >/dev/null 2>&1
[ -x "$TUNE_BIN" ] && "$TUNE_BIN" >/dev/null 2>&1
exit 0
