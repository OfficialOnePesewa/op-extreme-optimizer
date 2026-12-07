#!/usr/bin/env bash
# OP Extreme Optimizer - kernel tuning (BBRv3 + Aggressive) | @OfficialOnePesewa
# Improved with best practices from modern optimizers
set -uo pipefail

CONF="/etc/sysctl.d/99-op-extreme.conf"
STATE="/var/lib/op-extreme"
BACKUP="$STATE/sysctl-backup.conf"
VERSION="3.1.0-bbr3"

mkdir -p "$STATE"

echo "[optimize] Preparing modules..."
modprobe tcp_bbr 2>/dev/null || true
modprobe sch_fq 2>/dev/null || true
modprobe nf_conntrack 2>/dev/null || true

# ---------- Detect best congestion control ----------
KERNEL="$(uname -r)"
CC="cubic"
BBR_TYPE="none"

if echo "$KERNEL" | grep -qi xanmod; then
  if sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -qw bbr; then
    CC="bbr"
    BBR_TYPE="BBRv3 (XanMod)"
  fi
else
  if sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -qw bbr; then
    CC="bbr"
    BBR_TYPE="BBR v1 (stock)"
  fi
fi

# ---------- Buffer size based on RAM ----------
MEM_KB="$(awk '/MemTotal/{print $2}' /proc/meminfo 2>/dev/null || echo 0)"
if [ "$MEM_KB" -ge 7500000 ]; then
  BUF=134217728   # 128MB
elif [ "$MEM_KB" -ge 3800000 ]; then
  BUF=67108864    # 64MB
else
  BUF=33554432    # 32MB
fi

# ---------- Conntrack ----------
CT=""
if [ -e /proc/sys/net/netfilter/nf_conntrack_max ]; then
CT="net.netfilter.nf_conntrack_max = 524288
net.netfilter.nf_conntrack_udp_timeout = 30
net.netfilter.nf_conntrack_udp_timeout_stream = 120
net.netfilter.nf_conntrack_tcp_timeout_established = 7200"
fi

echo "[optimize] Writing $CONF"
echo "         Congestion : $CC → $BBR_TYPE"
echo "         Buffers    : $((BUF/1048576)) MB"

cat > "$CONF" <<EOF
# OP Extreme Optimizer $VERSION | @OfficialOnePesewa
# Aggressive tuning for high quality streaming + lossy networks

net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = $CC

# ===== Large buffers =====
net.core.rmem_default = 4194304
net.core.wmem_default = 4194304
net.core.rmem_max = $BUF
net.core.wmem_max = $BUF
net.core.optmem_max = 1048576
net.ipv4.tcp_rmem = 8192 1048576 $BUF
net.ipv4.tcp_wmem = 8192 1048576 $BUF
net.ipv4.udp_rmem_min = 32768
net.ipv4.udp_wmem_min = 32768

# ===== Streaming friendly =====
net.ipv4.tcp_limit_output_bytes = 262144
net.ipv4.tcp_notsent_lowat = 16384
net.ipv4.tcp_autocorking = 0
net.ipv4.tcp_thin_linear_timeouts = 1
net.ipv4.tcp_thin_dupack = 1

# ===== Strong loss recovery (mobile / unstable) =====
net.ipv4.tcp_recovery = 1
net.ipv4.tcp_early_retrans = 3
net.ipv4.tcp_dsack = 1
net.ipv4.tcp_frto = 2
net.ipv4.tcp_sack = 1
net.ipv4.tcp_fack = 1
net.ipv4.tcp_reordering = 12
net.ipv4.tcp_retries2 = 15
net.ipv4.tcp_syn_retries = 6
net.ipv4.tcp_synack_retries = 5
net.ipv4.tcp_orphan_retries = 3
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_base_mss = 1024

# ===== CGNAT / mobile keepalive =====
net.ipv4.tcp_keepalive_time = 45
net.ipv4.tcp_keepalive_intvl = 10
net.ipv4.tcp_keepalive_probes = 6

# ===== Fast recovery after idle =====
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_no_metrics_save = 1
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_window_scaling = 1
net.ipv4.tcp_timestamps = 1
net.ipv4.tcp_fin_timeout = 10
net.ipv4.tcp_tw_reuse = 1

# ===== High concurrency =====
net.core.netdev_max_backlog = 100000
net.core.netdev_budget = 800
net.core.netdev_budget_usecs = 10000
net.core.somaxconn = 32768
net.ipv4.tcp_max_syn_backlog = 32768
net.ipv4.tcp_max_tw_buckets = 1000000
net.ipv4.ip_local_port_range = 10240 65535
net.ipv4.ip_forward = 1
fs.file-max = 4194304
vm.swappiness = 10
$CT
EOF

# Backup original values
touch "$BACKUP"
awk -F= '/^[a-z]/{gsub(/[ \t]/,"",$1); print $1}' "$CONF" | while read -r k; do
  grep -q "^$k = " "$BACKUP" && continue
  v="$(sysctl -n "$k" 2>/dev/null)" && printf '%s = %s\n' "$k" "$v" >> "$BACKUP"
done

sysctl -q -e -p "$CONF" >/dev/null 2>&1 || true

# File descriptor limits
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

# Smart Swap (only if no swap exists and RAM < 4GB)
if [ -z "$(swapon --show)" ] && [ "$MEM_KB" -lt 4000000 ]; then
  echo "[optimize] Creating 2GB swapfile..."
  fallocate -l 2G /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=2048
  chmod 600 /swapfile
  mkswap /swapfile >/dev/null
  swapon /swapfile
  grep -q '/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# Self-healing timer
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

echo "[optimize] Done."
echo "         Active CC     : $(sysctl -n net.ipv4.tcp_congestion_control) → $BBR_TYPE"
echo "         Default qdisc : $(sysctl -n net.core.default_qdisc)"
