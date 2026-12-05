#!/usr/bin/env bash
# OP Extreme Optimizer - installer | @OfficialOnePesewa
set -uo pipefail

RAW="https://raw.githubusercontent.com/OfficialOnePesewa/op-extreme-optimizer/main"
DIR="/opt/op-extreme"
FILES=(
  op-extreme
  scripts/optimize.sh
  scripts/net.sh
  scripts/install-badvpn.sh
  scripts/status.sh
  scripts/speed.sh
  scripts/diag.sh
  scripts/rollback.sh
  systemd/op-badvpn-udpgw.service
)

die() { echo "ERROR: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "Run as root (use sudo)."
[ -d /run/systemd/system ] || die "systemd is required (Debian, Ubuntu, Alma, Rocky, CentOS, RHEL, Fedora)."

if command -v apt-get >/dev/null 2>&1; then PM=apt
elif command -v dnf >/dev/null 2>&1; then PM=dnf
elif command -v yum >/dev/null 2>&1; then PM=yum
else die "Unsupported OS: needs apt, dnf or yum."; fi

if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt -cq 2>/dev/null; then
  echo "WARNING: container VPS (OpenVZ/LXC) detected - kernel tuning may be limited by the host."
fi

echo "[1/4] Installing dependencies ($PM)..."
if [ "$PM" = apt ]; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq </dev/null >/dev/null 2>&1
  PKGS="curl ca-certificates iproute2 iptables procps ethtool"
else
  PKGS="curl ca-certificates iproute iproute-tc iptables-nft procps-ng ethtool"
fi
for p in $PKGS; do
  if [ "$PM" = apt ]; then
    apt-get install -y -qq "$p" </dev/null >/dev/null 2>&1
  else
    "$PM" install -y -q "$p" </dev/null >/dev/null 2>&1
  fi || true
done
for c in curl ip sysctl; do
  command -v "$c" >/dev/null 2>&1 || die "Required command missing: $c"
done
command -v tc >/dev/null 2>&1 || echo "WARNING: 'tc' not found - queue tuning will be skipped."

echo "[2/4] Downloading files..."
mkdir -p "$DIR/scripts" "$DIR/systemd"
for f in "${FILES[@]}"; do
  tmp="$(mktemp)"
  ok=0
  for _ in 1 2 3; do
    if curl -fsSL --connect-timeout 15 --max-time 60 "$RAW/$f" -o "$tmp" && [ -s "$tmp" ]; then
      ok=1; break
    fi
    sleep 2
  done
  if [ "$ok" != 1 ]; then
    rm -f "$tmp"; die "Failed to download: $f"
  fi
  sed -i 's/\r$//' "$tmp"
  mode=0755
  case "$f" in systemd/*) mode=0644 ;; esac
  install -m "$mode" "$tmp" "$DIR/$f"
  rm -f "$tmp"
done
ln -sf "$DIR/op-extreme" /usr/local/bin/op-extreme

echo "[3/4] Applying optimizations..."
"$DIR/op-extreme" apply </dev/null

echo "[4/4] Done."
echo "Commands: op-extreme status | speed | diag | set | apply | badvpn | rollback"
