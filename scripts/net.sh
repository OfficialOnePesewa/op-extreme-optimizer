#!/usr/bin/env bash
# OP Extreme - live network tuning | @OfficialOnePesewa
CFG="/etc/op-extreme.conf"
QDISC="fq"; MSS="1360"; RATE=""
[ -f "$CFG" ] && . "$CFG"

IF="$(ip -o -4 route show to default 2>/dev/null | awk '{print $5; exit}')"

clear_mss() {
  command -v iptables >/dev/null 2>&1 || return 0
  iptables -t mangle -S FORWARD 2>/dev/null | grep TCPMSS | sed 's/^-A/-D/' | while read -r r; do
    iptables -t mangle $r 2>/dev/null || true
  done
}

if [ "${1:-}" = "--off" ]; then
  clear_mss
  [ -n "$IF" ] && tc qdisc del dev "$IF" root 2>/dev/null
  exit 0
fi

if [ -n "$IF" ]; then
  ip link set dev "$IF" txqueuelen 20000 2>/dev/null
  if command -v tc >/dev/null 2>&1; then
    case "$QDISC" in
      cake)
        modprobe sch_cake 2>/dev/null
        tc qdisc replace dev "$IF" root cake ${RATE:+bandwidth $RATE} besteffort flows 2>/dev/null \
          || tc qdisc replace dev "$IF" root fq_codel 2>/dev/null ;;
      fq_codel) tc qdisc replace dev "$IF" root fq_codel 2>/dev/null ;;
      *)        tc qdisc replace dev "$IF" root fq 2>/dev/null ;;
    esac
  fi
  command -v ethtool >/dev/null && ethtool -K "$IF" gro on gso on tso on >/dev/null 2>&1
fi

clear_mss
if command -v iptables >/dev/null 2>&1; then
  iptables -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --set-mss "$MSS" 2>/dev/null
fi

# Higher initial window
DEF=$(ip route show default 2>/dev/null | head -n1)
if [ -n "$DEF" ]; then
  ROUTE=$(echo "$DEF" | sed 's/ initcwnd [0-9]*//; s/ initrwnd [0-9]*//')
  ip route replace $ROUTE initcwnd 40 initrwnd 40 2>/dev/null || true
fi

echo "net: iface=$IF qdisc=$QDISC mss=$MSS"
