# Slice: bin

## Duties

Shell entrypoint and healthcheck for the TailZeroTrust container. The image is built locally from Ubuntu 24.04, so no upstream base image or host bootstrap is required. `entrypoint.sh` starts dbus and WARP manually, pins consumer WARP to WireGuard, starts mihomo, installs firewall rules, and launches Tailscale through `containerboot`. `healthcheck.sh` enforces tg-* chains, WARP connectivity, mihomo health and proxy egress, and Tailscale `/healthz`, then records a healthy epoch.

## Files

- `entrypoint.sh` — main container entrypoint: dbus and warp-svc startup, WARP enrollment and protocol selection, optional usque proxy with `USQUE_IP_VERSION` family selection, mihomo proxy startup, TailGuard firewall (iptables/ip6tables/nftables), Tailscale daemon launch.
- `healthcheck.sh` — Docker healthcheck: firewall chain enforcement, WARP/mihomo/proxy-trace/Tailscale probes, delayed-script runner. This script is copied into the image and declared as its HEALTHCHECK.

## Key Risks & Invariants

- Must run under `set -eu` (entrypoint and healthcheck); `pipefail` stays deferred because `/bin/sh` is POSIX (see DECISIONS). Firewall rules must be idempotent on re-runs.
- Healthcheck is the container's liveness gate. In `ipv6` mode it requires an IPv6 `warp=on` trace and a failed connection to an IPv4 literal. In `dual` mode it requires `warp=on` through both proxy listen families.
- Do not break the WARP firewall exceptions (0x80000 mark) or tailnet routing. Consumer WARP is pinned to WireGuard; Zero Trust and connector mode keep the protocol from MDM.