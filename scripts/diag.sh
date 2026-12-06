#!/usr/bin/env bash
# OP Extreme Optimizer - diagnostics | @OfficialOnePesewa
IF="$(ip -o -4 route show to default 2>/dev/null | awk '{print $5; exit}')"

echo "=== CPU / RAM ==="
echo "cores: $(nproc) | $(uptime | sed 's/.*load/load/')"
free -m | awk 'NR<=2'
ps -eo pcpu,pmem,comm --sort=-pcpu | head -6

echo; echo "=== Interface $IF (errors/drops) ==="
ip -s link show "$IF" | tail -n +3

echo; echo "=== Qdisc ==="
tc -s qdisc show dev "$IF" 2>/dev/null | head -8

echo; echo "=== Kernel counters (since boot) ==="
nstat -az 2>/dev/null | grep -E 'UdpRcvbufErrors|UdpSndbufErrors|UdpInErrors|TcpRetransSegs|TcpExtListenDrops|IpExtInDiscards|IpFragCreates|IpFragFails|IpReasmReqds|IpReasmFails'

echo; echo "=== Conntrack ==="
if [ -r /proc/sys/net/netfilter/nf_conntrack_count ]; then
  echo "$(cat /proc/sys/net/netfilter/nf_conntrack_count) / $(cat /proc/sys/net/netfilter/nf_conntrack_max)"
fi

echo; echo "=== Crashes / restarts / OOM ==="
echo "OOM kills: $(dmesg 2>/dev/null | grep -ci 'out of memory')"
for u in $(systemctl list-units --type=service --state=running --no-legend 2>/dev/null | awk '{print $1}' | grep -Ei 'zivpn|udp|hysteria|trojan|badvpn'); do
  echo "$u restarts=$(systemctl show -p NRestarts --value "$u" 2>/dev/null)"
done

echo; echo "=== VPN config limits (speed caps / windows) ==="
for f in $(find /etc -maxdepth 3 -name 'config.json' 2>/dev/null | grep -Ei 'zivpn|udp|hysteria'); do
  echo "# $f"
  grep -Ei '"(up|down)_mbps"|window|max_conn|recv_' "$f" 2>/dev/null
done

echo; echo "=== Server -> internet loss/latency ==="
for h in 1.1.1.1 8.8.8.8; do
  echo "$h: $(ping -c 20 -i 0.2 -q "$h" 2>/dev/null | tail -2 | tr '\n' ' ')"
done

echo; echo "=== Path MTU to 1.1.1.1 ==="
for s in 1472 1400 1360 1300 1200; do
  if ping -c1 -W1 -M do -s "$s" 1.1.1.1 >/dev/null 2>&1; then echo "payload $s: ok"; else echo "payload $s: BLOCKED"; fi
done

echo; echo "=== Streaming reachability (from server) ==="
for u in https://www.youtube.com https://www.netflix.com; do
  curl -s -o /dev/null --max-time 10 -w "$u dns=%{time_namelookup}s connect=%{time_connect}s ttfb=%{time_starttransfer}s\n" "$u"
done
