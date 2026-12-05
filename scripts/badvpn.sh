#!/usr/bin/env bash
# 🛰️ scripts/badvpn.sh - OP Extreme BadVPN Manager
# Author: OfficialOnePesewa
set -uo pipefail

ROOT_DIR="\( (cd " \)(dirname "$(readlink -f "$0")")/.." && pwd)"
PORTS="${PORTS:-7100 7200 7300}"
BIND="0.0.0.0"
UNIT_DIR="/etc/systemd/system"

require_root() { [ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }; }

install_badvpn() {
  require_root
  echo "📦 Installing BadVPN (udpgw)..."

  if ! command -v badvpn-udpgw >/dev/null 2>&1; then
    apt-get update -qq
    apt-get install -y -qq build-essential cmake git screen || true
    cd /tmp
    rm -rf badvpn
    git clone --depth 1 https://github.com/ambrop72/badvpn.git
    cd badvpn
    mkdir build && cd build
    cmake .. -DBUILD_NOTHING_BY_DEFAULT=1 -DBUILD_UDPGW=1
    make -j"$(nproc)"
    cp udpgw/badvpn-udpgw /usr/local/bin/
    chmod +x /usr/local/bin/badvpn-udpgw
  fi

  for port in $PORTS; do
    cat > "$UNIT_DIR/badvpn-udpgw@$port.service" <<EOF
[Unit]
Description=BadVPN UDPGW on port %i
After=network.target
[Service]
ExecStart=/usr/local/bin/badvpn-udpgw --listen-addr ${BIND}:%i --max-clients 2000 --max-connections-for-client 20
Restart=always
RestartSec=3
LimitNOFILE=65535
[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable --now "badvpn-udpgw@$port.service"
    echo "   ✅ BadVPN running on port $port"
  done
}

status_badvpn() {
  for port in $PORTS; do
    if systemctl is-active --quiet "badvpn-udpgw@$port.service"; then
      echo "✅ Port $port : ACTIVE"
    else
      echo "❌ Port $port : INACTIVE"
    fi
  done
}

case "${1:-}" in
  install)   install_badvpn ;;
  status)    status_badvpn ;;
  restart)
    for p in $PORTS; do systemctl restart "badvpn-udpgw@$p.service"; done
    status_badvpn
    ;;
  stop)
    for p in $PORTS; do systemctl stop "badvpn-udpgw@$p.service"; done
    ;;
  *)
    echo "Usage: op-badvpn {install|status|restart|stop}"
    echo "Default ports: $PORTS"
    ;;
esac
