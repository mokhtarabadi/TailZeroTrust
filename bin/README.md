# Slice: bin

## Duties

Shell entrypoint and healthcheck for the TailZeroTrust container. The image is built locally from Ubuntu 24.04, so no upstream base image or host bootstrap is required. With `WARP_ENABLE=1`, `entrypoint.sh` starts dbus and the official WARP daemon manually, pins consumer WARP to WireGuard, installs WARP-bound firewall rules, and launches Tailscale through `containerboot`. With `WARP_ENABLE=0`, it skips WARP and forwards exit-node traffic through Docker's network interface. `healthcheck.sh` enforces tg-* chains, checks WARP only when enabled, checks Tailscale `/healthz`, then records a healthy epoch.

## Files

- `entrypoint.sh` — main container entrypoint: dbus and warp-svc startup, WARP enrollment and protocol selection, TailGuard firewall (iptables/ip6tables/nftables), Tailscale daemon launch.
- `healthcheck.sh` — Docker healthcheck: firewall chain enforcement, WARP and Tailscale probes, delayed-script runner. This script is copied into the image and declared as its HEALTHCHECK.

## Key Risks & Invariants

- Must run under `set -eu` (entrypoint and healthcheck); `pipefail` stays deferred because `/bin/sh` is POSIX (see DECISIONS). Firewall rules must be idempotent on re-runs.
- Healthcheck is the container's liveness gate. A failing WARP or Tailscale probe restarts the container.
- Do not break the WARP firewall exceptions (0x80000 mark) or tailnet routing. Consumer WARP is pinned to WireGuard; Zero Trust and connector mode keep the protocol from MDM.
- Direct mode must allow `tailscale0` to Docker's default-route interface and masquerade that traffic. No other forward path is permitted.
