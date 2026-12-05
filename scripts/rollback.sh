#!/usr/bin/env bash
ROOT_DIR="\( (cd " \)(dirname "$(readlink -f "$0")")/.." && pwd)"
. "$ROOT_DIR/lib/detect.sh"
op_banner
echo "↩️  Rolling back..."
systemctl disable --now op-extreme-watchdog.timer op-extreme-qdisc.service 2>/dev/null || true
rm -f /etc/sysctl.d/99-op-extreme.conf /usr/local/sbin/op-extreme-qdisc
rm -f /etc/systemd/system/op-extreme-*.service /etc/systemd/system/op-extreme-*.timer
systemctl daemon-reload
echo "✅ Rollback complete. Reboot recommended for full reset."
