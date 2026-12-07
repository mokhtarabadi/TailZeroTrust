# TailZeroTrust (mihomo)

Docker Compose setup for TailZeroTrust: a Tailscale exit node whose traffic egresses through Cloudflare WARP / Zero Trust. This project adds **mihomo** (mixed HTTP/SOCKS5 proxy on port `7890`) that also egresses through WARP.

## Files

- `docker-compose.yml` - runtime definition (host bind mounts, `env_file: .env`)
- `.env.example` - documented configuration template
- `.env` - local secrets/config (gitignored)
- `bin/entrypoint.sh` - container bootstrap (WARP, mihomo, firewall, Tailscale)
- `bin/healthcheck.sh` - container health gate (WARP, mihomo, Tailscale, firewall)
- `mihomo-config.yaml` - mihomo mixed-proxy config

## Setup

1. Copy env template and fill values:
   ```sh
   cp .env.example .env
   chmod 600 .env
   ```
2. Set at least `TS_AUTHKEY` in `.env` for unattended Tailscale login.
3. Build locally and start/recreate:
   ```sh
   docker compose build
   docker compose up -d --force-recreate
   ```
4. Verify:
   ```sh
   docker compose ps
   docker logs --tail 80 tailzerotrust-mihomo
   docker exec tailzerotrust-mihomo sh -c 'warp-cli --accept-tos status; tailscale status'
   curl -fsS https://www.cloudflare.com/cdn-cgi/trace | grep warp
   ```

## Runtime Data

- `./state` - Tailscale state (host bind mount, gitignored)
- `./warp` - Cloudflare WARP state (host bind mount, gitignored)

These directories contain runtime data and should remain gitignored. Project files should be owned by `1000:1000`; runtime data may be root-owned by container processes.

## Notes

- If Tailscale is logged out, the container healthcheck fails because `ts-*` iptables chains are not installed. Fix by setting a valid `TS_AUTHKEY` in `.env` and recreating.
- WARP consumer registration is persisted in `./warp`; Tailscale state is persisted in `./state`.
- Image is built locally from Ubuntu 24.04. WARP, Tailscale with the three patches, and mihomo are installed during `docker build`; there is no upstream image and no host bootstrap step.

## Ports

Port 7890 TCP on host maps to mihomo mixed proxy. Port 8086 TCP maps to the optional usque HTTP proxy when `USQUE_ENABLE=1`. Port 41642 UDP on host maps to Tailscale 41641 UDP in container.

| Port | Protocol | Purpose |
|---|---|---|
| 7890/tcp host | TCP | mihomo mixed proxy HTTP plus SOCKS5 |
| 41642/udp host to 41641/udp container | UDP | Tailscale direct connections |
| 9090 inside container only | TCP | mihomo external controller |

## Stable Identity

Container name is tailzerotrust-mihomo. Default hostname is warp-exit-mihomo via TS_HOSTNAME. Tailnet IPv4 100.74.8.111 shown in prior runs is an example only and changes when ./state is recreated. Tailscale state persists in ./state. WARP state persists in ./warp. Both paths are gitignored. Do not delete ./state unless a new tailnet node is intended.

## Zero Trust Enrollment

Leave WARP_ORGANIZATION empty for consumer WARP. For Zero Trust set WARP_ORGANIZATION plus WARP_AUTH_CLIENT_ID and WARP_AUTH_CLIENT_SECRET in .env. Alternative is WARP_CONNECTOR_TOKEN.

## Local Image Build

Run `docker compose build` on any clean host. The Dockerfile starts from `ubuntu:24.04`, installs the official `cloudflare-warp` apt package, builds Tailscale v1.106.4 and `containerboot` from source with the three patches in `tailscale-patches/`, and installs mihomo v1.19.34 with digest verification. Compose uses `pull_policy: build` and image `tailzerotrust-mihomo:local`. No upstream image or bootstrap script is involved.

## How It Works

WARP routes egress through CloudflareWARP interface with firewall guard; consumer mode is pinned to WireGuard. Patched Tailscale keeps tailnet routes and ignores CloudflareWARP interface. Forwarded tailnet packets leave only through WARP and drop when WARP is down. mihomo runs in the container network namespace. `MIHOMO_IP_VERSION=dual` allows both IPv4 and IPv6 on port 7890. Set `ipv6` to force IPv6-only. The usque proxy on 8086 uses `USQUE_IP_VERSION` with `dual`, `ipv4`, or `ipv6`. Tailscale exit-node forwarding still carries both WARP address families.

## Advanced Settings

See .env.example for full keys. Key vars are TS_AUTHKEY, TS_HOSTNAME, TS_PORT, WARP_ORGANIZATION, WARP_AUTH_CLIENT_ID, WARP_AUTH_CLIENT_SECRET, WARP_CONNECTOR_TOKEN, WARP_PROTOCOL, TG_EXPOSE_HOST, TG_NAMESERVERS, MIHOMO_IP_VERSION, USQUE_ENABLE, USQUE_PORT, USQUE_MODE, and USQUE_IP_VERSION.
