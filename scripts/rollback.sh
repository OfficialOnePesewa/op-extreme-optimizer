#!/usr/bin/env bash
# OP Extreme Optimizer - rollback | @OfficialOnePesewa
set -uo pipefail
STATE="/var/lib/op-extreme"

bash /opt/op-extreme/scripts/net.sh --off
rm -f /etc/op-extreme.conf

echo "[rollback] Restoring original kernel values..."
rm -f /etc/sysctl.d/99-op-extreme.conf
[ -f "$STATE/sysctl-backup.conf" ] && sysctl -q -e -p "$STATE/sysctl-backup.conf" >/dev/null 2>&1
sysctl -q --system >/dev/null 2>&1

rm -f /etc/security/limits.d/99-op-extreme.conf
rm -f /etc/systemd/system.conf.d/99-op-extreme.conf

systemctl disable --now op-extreme-net.timer >/dev/null 2>&1 || true
systemctl disable op-extreme-net.service >/dev/null 2>&1 || true
rm -f /etc/systemd/system/op-extreme-net.service /etc/systemd/system/op-extreme-net.timer
systemctl daemon-reload

rm -f "$STATE/sysctl-backup.conf"
echo "[rollback] Done. BadVPN UDPGW left running (stop: systemctl disable --now op-badvpn-udpgw@7300)."
