# Architectural Decisions: bin

## 2026-11-26 ADR-001: Initial Slice Baseline

- **Context:** Baseline documentation initialized via governance.
- **Decision:** Adopting Living Folder Docs standard for this component.
- **Consequences:** All future structural or contract changes must be recorded here.
- **Rollback:** N/A (baseline adoption).

## 2026-11-28 ADR-002: Harden Shell Strict Mode (set -eu)

- **Context:** Defensive Shell Protocol mandates strict mode. entrypoint.sh used `set -e` only; healthcheck.sh had no strict mode. POSIX sh lacks `pipefail` (ShellCheck SC3040), so bash pipefail was deferred to avoid interpreter risk.
- **Decision:** Enable `set -eu` in both scripts. Audit all variable references to use `${VAR:-}` default syntax so `-u` (nounset) cannot abort on legitimately unset optional env vars. Defer `pipefail` until a bash migration is approved.
- **Consequences:** Latent unset-variable bugs now fail fast instead of silently expanding to empty. No change to firewall/routing logic or nftables rules; idempotency preserved.
- **Rollback:** Revert `set -eu` to prior state and remove default-syntax edits via git checkout (Manager-directed).
- 2026-11-28 follow-up: restored `STARTUP_EPOCH_PATH` definition immediately after `set -eu` (hotfix) and tightened `TG_EXPOSE_HOST`/`WARP_CONNECT_TIMEOUT` numeric defaults in guards. Verified shellcheck clean.
- 2026-11-28 QA second hotfix: HEALTHZ_CODE curl fallback (2>/dev/null || echo 000) for set -e safety.
- 2026-11-28 review fix: stripped task-number reference from tailscale-patches/README.md; factual diff refreshed.

## 2026-12-06 ADR-003: Local Ubuntu build and authoritative healthcheck

- **Context:** The upstream base image and its host bootstrap step were removed. All components now install during `docker build` from Ubuntu 24.04. The WARP client now defaults to MASQUE, and the repo's hardened healthcheck was not copied into the image.
- **Decision:** Build Tailscale v1.106.4 and `containerboot` from source with the three patches applied, install `cloudflare-warp` from the official apt repository, pin consumer WARP to WireGuard, copy `bin/healthcheck.sh` into the image, and declare it as the Docker HEALTHCHECK. Keep `set -eu` in both scripts; `pipefail` remains deferred under POSIX sh.
- **Consequences:** Builds are larger and slower but fully local and reproducible. A failing proxy trace now fails the container health gate. Zero Trust and connector enrollment keep their MDM-controlled tunnel protocol.
- **Rollback:** Restore the previous Dockerfile, compose file, and scripts from git history and reintroduce the retired bootstrap step.

## 2026-12-06 ADR-004: Enable IPv6 in the mihomo proxy

- **Context:** The container already has an IPv6-enabled bridge and ip6tables rules, and WARP provides a global IPv6 address on the CloudflareWARP interface, but mihomo had `ipv6: false`.
- **Decision:** Set `ipv6: true` in mihomo-config.yaml, keep DIRECT routing and port 7890, and add an IPv6 Cloudflare trace probe to healthcheck.sh alongside the IPv4 probe.
- **Consequences:** Proxy egress now works over both families; verification confirmed `warp=on` through `http://[::1]:7890`. A missing IPv6 route now fails the container health gate.
- **Rollback:** Set `ipv6: false` and remove the IPv6 healthcheck probe.

## 2026-12-07 ADR-005: Optional IPv6-only proxy egress

- **Context:** Tailnet peers need both WARP address families through the exit node, but proxy clients on port 7890 must be forced onto IPv6. Sites without IPv6 should fail.
- **Decision:** Add `MIHOMO_IP_VERSION` with values `ipv6` (default) and `dual`. The `ipv6` value writes a named `direct` outbound with `ip-version: ipv6`. Tailscale forwarding, firewall rules, and WARP enrollment stay unchanged.
- **Consequences:** Proxy clients always see a Cloudflare IPv6 source when the switch is `ipv6`. IPv4-only destinations fail. Setting `dual` restores the previous proxy behavior without a rebuild of Tailscale.
- **Rollback:** Set `MIHOMO_IP_VERSION=dual` and recreate the container.

## 2026-12-07 ADR-006: Optional separate usque proxy

- **Context:** The desktop usque-app cannot run unattended in this container. The headless `usque` CLI can register its own WARP identity and expose an HTTP or SOCKS proxy without a TUN device.
- **Decision:** Gate it with `USQUE_ENABLE`. Register before `warp-svc` takes the default route, persist `config.json` in `/var/lib/usque`, pin the MASQUE endpoint to the physical gateway, and listen on port 8086. Never start `nativetun`.
- **Consequences:** Enabled deployments have a second Cloudflare WARP account. Its proxy traffic does not enter the existing `CloudflareWARP` tunnel. A failed registration leaves the exit node up and the usque health probe failing.
- **Rollback:** Set `USQUE_ENABLE=0` and recreate the container. Delete `./usque` only if the separate identity should be discarded.
- The usque proxy is started with `--local-dns --system-dns` so it resolves names via the host `/etc/resolv.conf` instead of trying to use the main WARP tunnel's DNS. This avoids the "dns resolve failed: ip version error" seen with the mihomo IPv6-only outbound.

## 2026-12-07 ADR-007: Dual-stack default for both proxies

- **Context:** Both proxies were forced to IPv6. The Manager requested IPv4 for both while preserving Tailscale exit-node behavior.
- **Decision:** Default `MIHOMO_IP_VERSION=dual` and `USQUE_IP_VERSION=dual`. `USQUE_IP_VERSION` maps to usque's `-S` (IPv4 only) and `-F` (IPv6 only) flags, with no family flags for `dual`. Pin the MASQUE endpoint into the main routing table so WARP policy routing does not capture it.
- **Consequences:** Proxy clients reach IPv4 and IPv6 destinations. IPv4-only sites work again. Healthcheck probes both families for usque in dual mode.
- **Rollback:** Set both switches to `ipv6` and recreate the container.

## 2026-12-07 ADR-008: Remove extra proxy stacks

- **Context:** The Manager requested only the official Cloudflare WARP client and Tailscale. The separately built mihomo proxy and the second WARP usque proxy were no longer wanted.
- **Decision:** Remove both from Dockerfile, entrypoint, healthcheck, compose, environment, workflows and living-folder docs. Delete `mihomo-config.yaml` and the mihomo release-tracking workflow. Rename the image, container and default Tailscale hostname to drop the `mihomo` suffix.
- **Consequences:** The container publishes only Tailscale UDP 41642 and has no local HTTP/SOCKS proxy. Healthcheck no longer depends on proxy traces. Tailscale exit-node forwarding through official WARP is unchanged.
- **Rollback:** Restore the previous Dockerfile, compose, entrypoint and healthcheck from git history and rebuild the proxy-enabled image.

## 2026-12-07 ADR-009: Optional WARP client

- **Context:** Some deployments want a Tailscale exit node without Cloudflare WARP. The previous entrypoint always started `warp-svc` and required a WARP connection.
- **Decision:** Add `WARP_ENABLE` with default `1`. When `0`, skip WARP daemon, enrollment and protocol setup; do not install WARP-specific firewall rules; allow and masquerade `tailscale0` to Docker's default-route interface; skip the WARP healthcheck probe.
- **Consequences:** Tailscale peers keep exit-node access with Docker's public IP when WARP is disabled. No WARP failure can block startup. WARP-enabled behavior is unchanged.
- **Rollback:** Set `WARP_ENABLE=1` and recreate the container.