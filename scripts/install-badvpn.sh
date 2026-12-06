#!/usr/bin/env bash
# OP Extreme Optimizer - BadVPN UDPGW installer | @OfficialOnePesewa
set -euo pipefail

VER="1.999.130"
SRC="https://github.com/ambrop72/badvpn/archive/refs/tags/${VER}.tar.gz"
BIN="/usr/local/bin/badvpn-udpgw"
PORTS=(7100 7200 7300)

if [ ! -x "$BIN" ]; then
  echo "[badvpn] Building BadVPN UDPGW $VER ..."
  if command -v apt-get >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq build-essential cmake curl ca-certificates tar </dev/null >/dev/null
  else
    PM="$(command -v dnf || command -v yum)"
    "$PM" install -y -q gcc make cmake tar curl </dev/null >/dev/null
  fi
  WORK="$(mktemp -d)"
  trap 'rm -rf "$WORK"' EXIT
  curl -fsSL --retry 3 --connect-timeout 15 "$SRC" -o "$WORK/badvpn.tar.gz"
  tar -xzf "$WORK/badvpn.tar.gz" -C "$WORK"
  mkdir -p "$WORK/build"
  cd "$WORK/build"
  cmake "$WORK/badvpn-$VER" -DBUILD_NOTHING_BY_DEFAULT=1 -DBUILD_UDPGW=1 \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 >/dev/null
  make -j"$(nproc)" >/dev/null
  install -m 0755 "$WORK/build/udpgw/badvpn-udpgw" "$BIN"
fi

install -m 0644 /opt/op-extreme/systemd/op-badvpn-udpgw.service \
  /etc/systemd/system/op-badvpn-udpgw@.service
systemctl daemon-reload

for p in "${PORTS[@]}"; do
  if systemctl is-active --quiet "op-badvpn-udpgw@$p"; then
    systemctl restart "op-badvpn-udpgw@$p" >/dev/null 2>&1 || true
    echo "[badvpn] 127.0.0.1:$p restarted with latest settings"
    continue
  fi
  if [ -n "$(ss -ltnH "sport = :$p" 2>/dev/null)" ]; then
    echo "[badvpn] WARNING: port $p is used by another service, skipping"
    continue
  fi
  systemctl enable --now "op-badvpn-udpgw@$p" >/dev/null 2>&1
  echo "[badvpn] started on 127.0.0.1:$p"
done
echo "[badvpn] Set UDPGW to 127.0.0.1:7300 in HTTP Custom."
