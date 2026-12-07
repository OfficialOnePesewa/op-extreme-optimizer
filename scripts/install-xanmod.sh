cat > /opt/op-extreme/scripts/install-xanmod.sh << 'EOF'
#!/usr/bin/env bash
# Install XanMod kernel for real BBRv3 | @OfficialOnePesewa
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }

if ! command -v apt-get >/dev/null 2>&1; then
  echo "❌ XanMod installer currently supports only Debian / Ubuntu."
  exit 1
fi

echo "════════════════════════════════════════════════════"
echo "  This will install XanMod kernel (real BBRv3)"
echo "  You MUST reboot after installation."
echo "════════════════════════════════════════════════════"
echo
read -rp "Continue? [y/N]: " ans
[[ "\( ans" =\~ ^[Yy] \) ]] || { echo "Cancelled."; exit 0; }

echo
echo "[1/3] Adding XanMod repository..."

# Remove old key if exists
rm -f /usr/share/keyrings/xanmod-archive-keyring.gpg 2>/dev/null || true

curl -fsSL https://dl.xanmod.org/gpg.key | gpg --dearmor -o /usr/share/keyrings/xanmod-archive-keyring.gpg

echo 'deb [signed-by=/usr/share/keyrings/xanmod-archive-keyring.gpg] http://deb.xanmod.org releases main' \
  > /etc/apt/sources.list.d/xanmod-release.list

apt-get update -qq

echo "[2/3] Detecting best package for your CPU..."

if grep -q avx2 /proc/cpuinfo; then
  PKG="linux-xanmod-x64v3"
  echo "      → Using x64v3 (modern CPU with AVX2)"
else
  PKG="linux-xanmod-x64v2"
  echo "      → Using x64v2 (older CPU)"
fi

echo "[3/3] Installing $PKG ..."
DEBIAN_FRONTEND=noninteractive apt-get install -y "$PKG"

echo
echo "════════════════════════════════════════════════════"
echo "  ✅ XanMod kernel installed successfully!"
echo
echo "  Please reboot now with this command:"
echo "      reboot"
echo
echo "  After reboot, run these commands:"
echo "      sudo op-extreme apply"
echo "      sudo op-extreme status"
echo "════════════════════════════════════════════════════"
EOF

chmod +x /opt/op-extreme/scripts/install-xanmod.sh
