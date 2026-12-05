#!/usr/bin/env bash
# 📄 install.sh - OP Extreme Optimizer (v3.0)
# Author: OfficialOnePesewa · Telegram: @OfficialOnePesewa
# One-liner:
# curl -fsSL https://raw.githubusercontent.com/OfficialOnePesewa/op-extreme-optimizer/main/install.sh | sudo bash
set -uo pipefail

REPO="OfficialOnePesewa/op-extreme-optimizer"
BRANCH="main"
INSTALL_DIR="/opt/op-extreme-optimizer"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

[ "$(id -u)" -eq 0 ] || { echo "❌ Run as root: curl ... | sudo bash"; exit 1; }

if ! command -v curl >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
  echo "📦 Installing dependencies..."
  apt-get update -y -qq && apt-get install -y -qq curl tar ca-certificates
fi

echo "⬇️  Downloading OP Extreme Optimizer..."
DOWNLOAD_OK=0
for attempt in 1 2 3 4 5 6; do
  if curl -fsSL --connect-timeout 20 --max-time 120 --retry 3 \
       "https://github.com/\( {REPO}/archive/refs/heads/ \){BRANCH}.tar.gz" \
       | tar -xz -C "$TMP"; then
    DOWNLOAD_OK=1
    break
  fi
  echo "   Attempt $attempt failed → retrying..."
  sleep 4
done

[ "$DOWNLOAD_OK" -eq 1 ] || { echo "❌ Download failed."; exit 1; }

SRC="$(find "$TMP" -maxdepth 1 -type d -name 'op-extreme-optimizer-*' | head -n1)"
[ -n "$SRC" ] || { echo "❌ Extract failed."; exit 1; }

echo "📁 Installing to $INSTALL_DIR ..."
rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR"
cp -r "$SRC"/. "$INSTALL_DIR"/
chmod +x "$INSTALL_DIR"/scripts/*.sh

ln -sf "$INSTALL_DIR/scripts/optimize.sh"  /usr/local/bin/op-optimize
ln -sf "$INSTALL_DIR/scripts/status.sh"    /usr/local/bin/op-status
ln -sf "$INSTALL_DIR/scripts/speedtest.sh" /usr/local/bin/op-speedtest
ln -sf "$INSTALL_DIR/scripts/rollback.sh"  /usr/local/bin/op-rollback
ln -sf "$INSTALL_DIR/scripts/badvpn.sh"    /usr/local/bin/op-badvpn

. "$INSTALL_DIR/lib/detect.sh"
op_banner
echo
op_show_system
echo

if "$INSTALL_DIR/scripts/optimize.sh"; then
  echo
  op_thanks
else
  echo
  echo "❌ Optimization failed. Run 'sudo op-rollback' to restore."
  exit 1
fi
