# TailZeroTrust

Docker Compose setup for TailZeroTrust: a Tailscale exit node whose traffic egresses through the official Cloudflare WARP client or Cloudflare Zero Trust. The image contains only the official WARP client and Tailscale.

## Files

- `docker-compose.yml` - runtime definition (host bind mounts, `env_file: .env`)
- `.env.example` - documented configuration template
- `.env` - local secrets/config (gitignored)
- `bin/entrypoint.sh` - container bootstrap (WARP, firewall, Tailscale)
- `bin/healthcheck.sh` - container health gate (WARP, Tailscale, firewall)
- `tailscale-patches/` - three source patches applied during the image build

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
   docker logs --tail 80 tailzerotrust
   docker exec tailzerotrust sh -c 'warp-cli --accept-tos status; tailscale status'
   docker exec tailzerotrust curl -fsS https://www.cloudflare.com/cdn-cgi/trace | grep warp
   ```

## Runtime Data

- `./state` - Tailscale state (host bind mount, gitignored)
- `./warp` - Cloudflare WARP state (host bind mount, gitignored)

These directories contain runtime data and should remain gitignored. Project files should be owned by `1000:1000`; runtime data may be root-owned by container processes.

## Notes

- If Tailscale is logged out, the container healthcheck fails because `ts-*` iptables chains are not installed. Fix by setting a valid `TS_AUTHKEY` in `.env` and recreating.
- WARP consumer registration is persisted in `./warp`; Tailscale state is persisted in `./state`.
- Image is built locally from Ubuntu 24.04. WARP and Tailscale with the three patches are installed during `docker build`; there is no upstream image and no host bootstrap step.

## Ports

Only Tailscale needs a published port.

| Port | Protocol | Purpose |
|---|---|---|
| 41642/udp host to 41641/udp container | UDP | Tailscale direct connections |

## Stable Identity

Container name is `tailzerotrust`. Default hostname is `warp-exit` via `TS_HOSTNAME`. Tailnet IPv4 shown in prior runs is an example only and changes when `./state` is recreated. Tailscale state persists in `./state`. WARP state persists in `./warp`. Both paths are gitignored. Do not delete `./state` unless a new tailnet node is intended.

## Zero Trust Enrollment

Leave `WARP_ORGANIZATION` empty for consumer WARP. For Zero Trust set `WARP_ORGANIZATION` plus `WARP_AUTH_CLIENT_ID` and `WARP_AUTH_CLIENT_SECRET` in `.env`. Alternative is `WARP_CONNECTOR_TOKEN`.

## Local Image Build

Run `docker compose build` on any clean host. The Dockerfile starts from `ubuntu:24.04`, installs the official `cloudflare-warp` apt package, and builds Tailscale v1.106.4 and `containerboot` from source with the three patches in `tailscale-patches/`. Compose uses `pull_policy: build` and image `tailzerotrust:local`. No upstream image or bootstrap script is involved.

## How It Works

With `WARP_ENABLE=1`, WARP routes egress through the `CloudflareWARP` interface with a firewall guard; consumer mode is pinned to WireGuard. Patched Tailscale keeps tailnet routes and ignores the WARP interface. Forwarded tailnet packets leave only through WARP and drop when WARP is down. Set `WARP_ENABLE=0` to disable WARP entirely: the official WARP daemon does not start, and Tailscale exit-node traffic is forwarded and masqueraded through Docker's network interface instead.

## Advanced Settings

See `.env.example` for full keys. Key vars are `TS_AUTHKEY`, `TS_HOSTNAME`, `TS_PORT`, `WARP_ENABLE`, `WARP_ORGANIZATION`, `WARP_AUTH_CLIENT_ID`, `WARP_AUTH_CLIENT_SECRET`, `WARP_CONNECTOR_TOKEN`, `WARP_PROTOCOL`, `TG_EXPOSE_HOST`, and `TG_NAMESERVERS`.
