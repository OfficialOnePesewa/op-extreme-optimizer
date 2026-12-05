#!/usr/bin/env bash
# 🧩 lib/detect.sh - OP Extreme Optimizer v3.0
# Author: OfficialOnePesewa · Telegram: @OfficialOnePesewa

OP_AUTHOR="OfficialOnePesewa"
OP_TELEGRAM="@OfficialOnePesewa"
OP_VERSION="3.0"

op_detect_os() {
  OS_PRETTY="unknown"; OS_ID="unknown"; OS_VERSION="unknown"
  if [ -r /etc/os-release ]; then
    OS_PRETTY="\( (. /etc/os-release; echo " \){PRETTY_NAME:-unknown}")"
    OS_ID="\( (. /etc/os-release; echo " \){ID:-unknown}")"
    OS_VERSION="\( (. /etc/os-release; echo " \){VERSION_ID:-unknown}")"
  fi
  KERNEL="$(uname -r 2>/dev/null || echo unknown)"
  ARCH="$(uname -m 2>/dev/null || echo unknown)"
}

op_http() { curl -fsS --max-time 5 "$@" 2>/dev/null || true; }

op_name_from_text() {
  local t; t="$(echo "$1" | tr '[:upper:]' '[:lower:]')"
  case "$t" in
    *contabo*) echo "Contabo" ;;
    *hetzner*) echo "Hetzner" ;;
    *digitalocean*) echo "DigitalOcean" ;;
    *vultr*|*choopa*) echo "Vultr" ;;
    *linode*|*akamai*) echo "Linode (Akamai)" ;;
    *amazon*|*aws*) echo "Amazon AWS" ;;
    *google*) echo "Google Cloud" ;;
    *microsoft*|*azure*) echo "Microsoft Azure" ;;
    *oracle*) echo "Oracle Cloud" ;;
    *ovh*) echo "OVHcloud" ;;
    *scaleway*) echo "Scaleway" ;;
    *hostinger*) echo "Hostinger" ;;
    *racknerd*) echo "RackNerd" ;;
    *netcup*) echo "netcup" ;;
    *) ;;
  esac
}

op_public_ip() {
  PUBLIC_IP="$(op_http https://api.ipify.org)"
  [ -n "\( PUBLIC_IP" ] || PUBLIC_IP=" \)(op_http https://ifconfig.me)"
  PUBLIC_IP="$(echo "$PUBLIC_IP" | tr -d '[:space:]')"
}

op_detect_provider() {
  local dmi host
  dmi="$(cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name 2>/dev/null | tr '\n' ' ')"
  host="$(hostname -f 2>/dev/null || hostname 2>/dev/null || echo "")"
  VIRT="$(systemd-detect-virt 2>/dev/null || echo unknown)"
  PROVIDER=""; PROVIDER_SOURCE=""
  op_public_ip

  # Simple detection
  PROVIDER="$(op_name_from_text "$dmi $host")"
  [ -n "$PROVIDER" ] && PROVIDER_SOURCE="hardware/hostname" || PROVIDER="Unknown provider"
}

op_banner() {
  echo "════════════════════════════════════════════════════"
  echo "  🚀 OP EXTREME OPTIMIZER  ·  v$OP_VERSION"
  echo "  ⚡ Maximum Throughput · Zero-Buffer Streaming"
  echo "  👤 Author: $OP_AUTHOR"
  echo "  ✈️  Telegram: $OP_TELEGRAM"
  echo "════════════════════════════════════════════════════"
}

op_show_system() {
  op_detect_os
  op_detect_provider
  local ip
  ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}')"
  echo "🖥️  VPS provider   : $PROVIDER"
  echo "🐧 Operating sys  : $OS_PRETTY"
  echo "🧠 Kernel         : $KERNEL ($ARCH)"
  echo "🧪 Virtualization : $VIRT"
  echo "🌐 Private IP     : ${ip:-unknown}"
  echo "🌍 Public IP      : ${PUBLIC_IP:-unknown}"
}

op_thanks() {
  echo
  echo "🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌"
  echo "   ✅ OP EXTREME OPTIMIZER INSTALLED"
  echo "🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌🙌"
  echo
  echo "   Commands:"
  echo "   • sudo op-optimize     → Apply tuning"
  echo "   • sudo op-status       → Show status"
  echo "   • sudo op-speedtest    → Test speed"
  echo "   • sudo op-badvpn       → Manage BadVPN"
  echo "   • sudo op-rollback     → Undo everything"
  echo
  echo "   👤 $OP_AUTHOR · $OP_TELEGRAM"
}
