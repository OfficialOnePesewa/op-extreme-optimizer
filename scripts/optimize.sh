#!/usr/bin/env bash
# ⚡ scripts/optimize.sh - OP Extreme Optimizer v3.0
set -uo pipefail

ROOT_DIR="\( (cd " \)(dirname "$(readlink -f "$0")")/.." && pwd)"
. "$ROOT_DIR/lib/detect.sh"

CONF_SRC="$ROOT_DIR/config/99-op-extreme.conf"
SYSCTL_FILE="/etc/sysctl.d/99-op-extreme.conf"
TUNE_BIN="/usr/local/sbin/op-extreme-qdisc"
TUNE_UNIT="/etc/systemd/system/op-extreme-qdisc.service"
WD_SVC="/etc/systemd/system/op-extreme-watchdog.service"
WD_TIMER="/etc/systemd/system/op-extreme-watchdog.timer"
BACKUP_ROOT="/var/backups/op-extreme-optimizer"
BK="\( BACKUP_ROOT/ \)(date +%Y%m%d-%H%M%S)"

[ "$(id -u)" -eq 0 ] || { echo "❌ Run as root"; exit 1; }

op_banner
echo
op_show_system
echo

echo "🔍 Checking BBR..."
modprobe tcp_bbr 2>/dev/null || true
if ! sysctl net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -q bbr; then
  echo "❌ BBR not available. Install a modern kernel (XanMod recommended)."
  exit 1
fi

echo "💾 Creating backup → $BK"
mkdir -p "$BK"
sysctl -a 2>/dev/null | grep -E '^(net\.|fs\.|vm\.swappiness)' > "$BK/sysctl-before.txt"
[ -f "$SYSCTL_FILE" ] && cp -a "$SYSCTL_FILE" "$BK/"
ln -sfn "$BK" "$BACKUP_ROOT/latest"

echo "⚡ Applying Extreme Tuning..."
install -m 644 "$CONF_SRC" "$SYSCTL_FILE"
sysctl -p "$SYSCTL_FILE" > "$BK/sysctl-apply.log" 2>&1 || true

echo "🌐 Applying interface tuning..."
cat > "$TUNE_BIN" <<'EOF'
#!/bin/sh
DEF=$(ip route show default 2>/dev/null | head -n1)
IF=$(echo "$DEF" | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
[ -n "$IF" ] || exit 0
tc qdisc replace dev "$IF" root fq 2>/dev/null
ip link set dev "$IF" txqueuelen 30000 2>/dev/null
ethtool -G "$IF" rx 4096 tx 4096 >/dev/null 2>&1 || true
ethtool -K "$IF" gro on gso on tso on >/dev/null 2>&1 || true
ROUTE=$(echo "$DEF" | sed 's/ initcwnd [0-9]*//; s/ initrwnd [0-9]*//')
[ -n "$ROUTE" ] && ip route replace $ROUTE initcwnd 60 initrwnd 60 2>/dev/null || true
exit 0
EOF
chmod +x "$TUNE_BIN"
"$TUNE_BIN"

# Deep tune
[ -x "$ROOT_DIR/scripts/deeptune.sh" ] && "$ROOT_DIR/scripts/deeptune.sh" >/dev/null 2>&1 || true

# Systemd units
cat > "$TUNE_UNIT" <<EOF
[Unit]
Description=OP Extreme Optimizer interface tuning
After=network-online.target
Wants=network-online.target
[Service]
Type=oneshot
ExecStart=$TUNE_BIN
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF

cat > "$WD_SVC" <<EOF
[Unit]
Description=OP Extreme Optimizer Watchdog
[Service]
Type=oneshot
ExecStart=$ROOT_DIR/scripts/watchdog.sh
EOF

cat > "$WD_TIMER" <<EOF
[Unit]
Description=OP Extreme Optimizer Watchdog Timer
[Timer]
OnBootSec=90s
OnUnitActiveSec=5min
Unit=op-extreme-watchdog.service
[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now op-extreme-qdisc.service >/dev/null 2>&1
systemctl enable --now op-extreme-watchdog.timer >/dev/null 2>&1

echo
echo "🎉 OP Extreme Optimizer applied successfully!"
echo "   Congestion control : $(sysctl -n net.ipv4.tcp_congestion_control)"
echo "   Default qdisc      : $(sysctl -n net.core.default_qdisc)"
echo "   Max buffer         : $(sysctl -n net.core.rmem_max)"
echo
echo "   Next: sudo op-status   or   sudo op-badvpn install"
exit 0
