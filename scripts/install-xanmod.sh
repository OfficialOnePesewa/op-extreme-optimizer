#!/usr/bin/env bash
# Install XanMod for real BBRv3 | @OfficialOnePesewa
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }
command -v apt-get >/dev/null || { echo "Only Debian/Ubuntu supported"; exit 1; }

echo "This will install XanMod kernel (real BBRv3)."
echo "You MUST reboot afterwards."
read -rp "Continue? [y/N]: " ans
[[ "\( ans" =\~ ^[Yy] \) ]] || exit 0

rm -f /usr/share/keyrings/xanmod-archive-keyring.gpg
curl -fsSL https://dl.xanmod.org/gpg.key | gpg --dearmor -o /usr/share/keyrings/xanmod-archive-keyring.gpg
echo 'deb [signed-by=/usr/share/keyrings/xanmod-archive-keyring.gpg] http://deb.xanmod.org releases main' \
  > /etc/apt/sources.list.d/xanmod-release.list

apt-get update -qq

if grep -q avx2 /proc/cpuinfo; then
  PKG="linux-xanmod-x64v3"
else
  PKG="linux-xanmod-x64v2"
fi

echo "Installing $PKG ..."
DEBIAN_FRONTEND=noninteractive apt-get install -y "$PKG"

echo
echo "✅ XanMod installed. Please reboot now:"
echo "   reboot"
echo
echo "After reboot run:"
echo "   sudo op-extreme apply"
echo "   sudo op-extreme status"
