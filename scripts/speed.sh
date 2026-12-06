#!/usr/bin/env bash
# OP Extreme Optimizer - speed test in MB/s | @OfficialOnePesewa
URL="https://speed.cloudflare.com/__down?bytes=200000000"

mbs() { awk -v s="$1" 'BEGIN{printf "%.2f MB/s  (%.0f Mbps)", s/1048576, s*8/1000000}'; }

echo "Testing VPS download speed (15s per test)..."
s1="$(curl -s -o /dev/null -w '%{speed_download}' --max-time 15 "$URL" || true)"
echo "1 stream  : $(mbs "${s1:-0}")"

tmp="$(mktemp -d)"
for i in 1 2 3 4; do
  curl -s -o /dev/null -w '%{speed_download}\n' --max-time 15 "$URL" > "$tmp/$i" 2>/dev/null &
done
wait
s4="$(cat "$tmp"/* | awk '{t+=$1} END{print t+0}')"
rm -rf "$tmp"
echo "4 streams : $(mbs "$s4")"
echo "Congestion: $(sysctl -n net.ipv4.tcp_congestion_control) + $(sysctl -n net.core.default_qdisc)"
