# OP Extreme Optimizer

Network and kernel optimizer for VPN/proxy servers (ZIVPN UDP, UDP Custom, SSH, Trojan). It tunes the VPS for higher throughput and smoother streaming, installs BadVPN UDPGW, and includes tools to measure speed and find bottlenecks.

By [@OfficialOnePesewa](https://t.me/OfficialOnePesewa) · OP Data Solutions

## Install

Run as root or with sudo. This one line works with curl or wget:

```bash
(curl -fsSL https://raw.githubusercontent.com/OfficialOnePesewa/op-extreme-optimizer/main/install.sh || wget -qO- https://raw.githubusercontent.com/OfficialOnePesewa/op-extreme-optimizer/main/install.sh) | { if [ "$(id -u)" = 0 ]; then bash; else sudo bash; fi; }
```

To skip BadVPN:

```bash
curl -fsSL https://raw.githubusercontent.com/OfficialOnePesewa/op-extreme-optimizer/main/install.sh | sudo OP_SKIP_BADVPN=1 bash
```

## Supported systems

- Debian, Ubuntu
- AlmaLinux, Rocky, CentOS, RHEL, Fedora
- KVM, VMware, Hyper-V and other full-virtualization VPS

Requires systemd. Not supported: Alpine and other non-systemd systems. On OpenVZ/LXC containers the host limits kernel tuning, so some settings may not apply.

## What it does

- **BBR + fq** congestion control (falls back to cubic if BBR is unavailable)
- **Large socket buffers**, 32 MB or 64 MB depending on RAM, for more data in flight
- **Smooth streaming settings**: no slow start after idle, no stale metrics cache, MTU probing, low notsent watermark
- **TCP MSS clamp** (default 1360) to stop packet fragmentation inside tunnels
- **Queue tuning**: switchable fq, fq_codel or cake, with larger txqueuelen
- **Higher limits**: file descriptors, conntrack, backlog and listen queues
- **BadVPN UDPGW** built from source on 127.0.0.1:7100, 7200 and 7300
- **Self-healing**: network tuning is re-applied at boot and every 5 minutes
- **Safe**: ZIVPN, UDP Custom and your firewall/NAT rules are never modified, and `rollback` restores the original values

## Commands

| Command | Description |
|---|---|
| `op-extreme status` | Show current tuning and services |
| `op-extreme speed` | Server download test in MB/s (1 and 4 streams) |
| `op-extreme diag` | Find bottlenecks: CPU, drops, fragmentation, UDP buffers, VPN caps, loss |
| `op-extreme set qdisc <fq\|fq_codel\|cake>` | Change the queue discipline |
| `op-extreme set mss <1200-1460>` | Change the TCP MSS clamp |
| `op-extreme set rate <e.g. 180mbit\|off>` | Set the cake bandwidth limit |
| `op-extreme apply` | Re-apply everything |
| `op-extreme badvpn` | Install or refresh BadVPN UDPGW |
| `op-extreme rollback` | Undo all tuning |
| `op-extreme version` | Show version |

## Tuning for pauses and slow speed

Run `op-extreme diag` first and read the results:

- **UdpRcvbufErrors / UdpSndbufErrors above 0**: UDP buffers are overflowing
- **IpFragCreates above 0**: packets are fragmenting, so lower the MSS
- **A low `up_mbps` / `down_mbps` in the VPN config**: the VPN is limiting itself
- **One core at 100% CPU**: the VPN process is the bottleneck, not the network

Then test one change at a time, streaming for a few minutes after each:

```bash
op-extreme set mss 1300
op-extreme set qdisc fq_codel
```

If heavy downloaders make other users pause, try `cake` (optionally with `op-extreme set rate` at about 90% of your measured speed).

A server cannot exceed the customer's mobile signal. If a phone ping to the server (with the VPN off) shows more than 2% loss or large jitter, the pauses come from the mobile route and not the VPS.

## Client settings

Set UDPGW to `127.0.0.1:7300` in HTTP Custom. For large downloads, use a download manager with 8-16 connections.

## Repo layout

```
install.sh                    installer (bootstrap)
op-extreme                    CLI
scripts/optimize.sh           kernel and limits tuning
scripts/net.sh                live qdisc / MSS tuning
scripts/install-badvpn.sh     BadVPN UDPGW build and services
scripts/status.sh             status
scripts/speed.sh              MB/s speed test
scripts/diag.sh               diagnostics
scripts/rollback.sh           undo everything
systemd/op-badvpn-udpgw.service   UDPGW service template
```

Installed files live in `/opt/op-extreme`. Settings are in `/etc/sysctl.d/99-op-extreme.conf` and `/etc/op-extreme.conf`.

## Uninstall

```bash
op-extreme rollback
rm -rf /opt/op-extreme /usr/local/bin/op-extreme
```

BadVPN is left running by rollback. To stop it:

```bash
systemctl disable --now op-badvpn-udpgw@7100 op-badvpn-udpgw@7200 op-badvpn-udpgw@7300
```

## Notes

- A restart is not required, but a reboot makes the new file limits fully active.
- BBRv3 is not in stock kernels, so this uses BBR (v1).
- The speed test uses Cloudflare's public speed endpoint.

## Contact

Telegram: [@OfficialOnePesewa](https://t.me/OfficialOnePesewa)
