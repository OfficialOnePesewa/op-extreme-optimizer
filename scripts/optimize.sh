#!/usr/bin/env bash
# OP Extreme Optimizer - kernel tuning | @OfficialOnePesewa
set -uo pipefail

CONF="/etc/sysctl.d/99-op-extreme.conf"
STATE="/var/lib/op-extreme"
BACKUP="$STATE/sysctl-backup.conf"

mkdir -p "$STATE"
echo "[optimize] Preparing kernel modules..."
modprobe tcp_bbr 2>/dev/null || true
modprobe nf_conntrack 2>/dev/null || true

CC="cubic"
if sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -qw bbr; then
  CC="bbr"
fi

MEM_KB="$(awk '/MemTotal/{print $2}' /proc/meminfo)"
if [ "${MEM_KB:-0}" -ge 3800000 ]; then BUF=67108864; else BUF=33554432; fi

CT=""
if [ -e /proc/sys/net/netfilter/nf_conntrack_max ]; then
CT="net.netfilter.nf_conntrack_max = 262144
net.netfilter.nf_conntrack_udp_timeout = 30
net.netfilter.nf_conntrack_udp_timeout_stream = 90
net.netfilter.nf_conntrack_tcp_timeout_established = 7200"
fi

echo "[optimize] Writing $CONF (buffers: $((BUF/1048576)) MB) ..."
cat > "$CONF" <<EOF
# OP Extreme Optimizer v2.2 - @OfficialOnePesewa
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = $CC

# Buffers (more data in flight = higher MB/s)
net.core.rmem_default = 2097152
net.core.wmem_default = 2097152
net.core.rmem_max = $BUF
net.core.wmem_max = $BUF
net.core.optmem_max = 1048576
net.ipv4.tcp_rmem = 4096 524288 $BUF
net.ipv4.tcp_wmem = 4096 524288 $BUF
net.ipv4.udp_rmem_min = 32768
net.ipv4.udp_wmem_min = 32768
net.ipv4.tcp_limit_output_bytes = 1048576

# Smooth and persistent speed on H+ / LTE
net.ipv4.tcp_notsent_lowat = 131072
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_no_metrics_save = 1
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_sack = 1
net.ipv4.tcp_window_scaling = 1
net.ipv4.tcp_timestamps = 1
net.ipv4.tcp_reordering = 10

# Capacity
net.core.netdev_max_backlog = 32768
net.core.netdev_budget = 600
net.core.netdev_budget_usecs = 8000
net.core.somaxconn = 8192
net.ipv4.tcp_max_syn_backlog = 8192
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_keepalive_intvl = 30
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.ip_local_port_range = 10240 65535
net.ipv4.ip_forward = 1
fs.file-max = 2097152
vm.swappiness = 10
$CT
EOF

# Save original runtime values (new keys are added on re-runs)
touch "$BACKUP"
awk -F= '/^[a-z]/{gsub(/[ \t]/,"",$1); print $1}' "$CONF" | while read -r k; do
  grep -q "^$k = " "$BACKUP" && continue
  v="$(sysctl -n "$k" 2>/dev/null)" && printf '%s = %s\n' "$k" "$v" >> "$BACKUP"
done

sysctl -q -e -p "$CONF" >/dev/null 2>&1 || true

echo "[optimize] File limits..."
cat > /etc/security/limits.d/99-op-extreme.conf <<'EOF'
* soft nofile 1048576
* hard nofile 1048576
root soft nofile 1048576
root hard nofile 1048576
EOF
mkdir -p /etc/systemd/system.conf.d
cat > /etc/systemd/system.conf.d/99-op-extreme.conf <<'EOF'
[Manager]
DefaultLimitNOFILE=1048576
EOF

echo "[optimize] Self-healing network tuning (boot + every 5 min)..."
systemctl disable op-extreme-net.service >/dev/null 2>&1 || true
cat > /etc/systemd/system/op-extreme-net.service <<'EOF'
[Unit]
Description=OP Extreme network tuning
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/opt/op-extreme/op-extreme net
EOF
cat > /etc/systemd/system/op-extreme-net.timer <<'EOF'
[Unit]
Description=Re-apply OP Extreme network tuning

[Timer]
OnBootSec=30
OnUnitActiveSec=300

[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload
systemctl enable --now op-extreme-net.timer >/dev/null 2>&1 || true

echo "[optimize] Done. Congestion control: $CC + fq"
