# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed
- 2026-12-07 optional WARP: `WARP_ENABLE=0` skips the official WARP client and forwards Tailscale exit-node traffic through Docker's own network with masquerading. Default is `1`.
- 2026-12-07 dual-stack proxies: `MIHOMO_IP_VERSION=dual` and `USQUE_IP_VERSION=dual` are now the defaults. The usque proxy can be set to `ipv4` or `ipv6` with `-S` or `-F`. Its MASQUE endpoint is pinned to the main routing table so IPv4 egress works.
- 2026-12-07 optional usque proxy: `USQUE_ENABLE=1` registers a separate WARP identity and serves an HTTP proxy on port 8086. Started with `--local-dns --system-dns` and `--http2`. Its MASQUE endpoint is routed through the physical gateway so it does not nest inside `warp-svc`. Returns IPv6 egress by design. Default is off.
- 2026-12-07 proxy family switch: `MIHOMO_IP_VERSION=ipv6` forces port 7890 onto a named DIRECT outbound with `ip-version: ipv6`. `dual` restores both families. Tailscale exit-node forwarding is unchanged. Default is `ipv6`.
- Self-contained local Docker build: Dockerfile now builds from local `tailzerotrust-base:local` with mihomo overlay; `docker-compose.yml` uses `tailzerotrust-mihomo:local` and `pull_policy: build`.
- Compose hardened to host bind mounts (`./state`, `./warp`) with gitignored runtime data and `env_file: .env`; added comprehensive `.env.example`.
- Project cleanup: restored proper `.gitignore`, updated README/tailscale-patches docs, removed upstream remote/image references from active files.
- Local rebuild/deploy verified: `docker compose build` and `docker compose up -d --force-recreate` exit 0; container healthy with WARP Connected and Tailscale logged in.
- 2026-12-06 governance audit (read-only first, then patched): added mandatory first-read and conventions routing to AGENTS.md, an explicit task-state and staging contract, UI/UX DESIGN.md enforcement note, native edit-tool guardrail, and the detected `.opencode/goal-gc.log` runtime path in AGENTS.md and .gitignore. Verified all other audit criteria, absent optional specs, no deprecated or Lite Mode markers, and no duplicate ignore rules.
- 2026-12-06 IPv6 proxy support: mihomo now uses `ipv6: true` with DIRECT egress over both families; healthcheck probes the mixed port over IPv4 and IPv6 and requires `warp=on` in both traces.
- 2026-12-06 local build overhaul: Dockerfile now starts from `ubuntu:24.04` and installs `cloudflare-warp` from the official apt repository, builds Tailscale v1.106.4 plus `containerboot` from source with the three container patches, and installs mihomo v1.19.34 with GitHub digest verification. Removed the upstream image, `bin/bootstrap-base.sh`, and the legacy `workflow_call` hook. Consumer WARP is pinned to WireGuard; the repo healthcheck is copied into the image and enforces a `warp=on` proxy trace on port 7890.

### Removed
- 2026-12-07 extra proxy stacks: removed mihomo and the separate usque WARP proxy from image, entrypoint, healthcheck, compose, environment and workflows. Deleted `mihomo-config.yaml` and the mihomo release-tracking workflow. The image, container and default Tailscale hostname no longer carry the `mihomo` suffix. Only official WARP and Tailscale remain.

### Fixed
- Hotfix Task 05 QA: base provenance documented, compose tolerates missing .env with safe defaults, ownership evidence recorded, README ports and identity restored.
- Hotfix QA round 2: bootstrap asserts TS and WARP versions, strict shell restored, runtime health re-verified.
- Review fix: README operational reference restored and Dockerfile provenance clarified to state upstream derivation.
- Governance audit: `.gitignore` now covers OpenCode/goal runtime scratch paths, removed tracked `context-reports/` artifact, and documented runtime-state ignore rules in `AGENTS.md` and `docs/conventions.md`.

## [v1.104.7-warp2026.8.2115.0-mihomo.1] - 2026-11-28

### Added
- Governance onboarding: `AGENTS.md`, `docs/conventions.md`, Living Folder Docs for `bin/` and `tailscale-patches/`, Kanban task directories.
- 2026-11-26: Infra correctness & currency audit (task 01) plus follow-up GHA pins bump task (task 02). Audit verified base image, Tailscale, WARP, mihomo current; identified 5 GHA pin drifts.
- 2026-11-26: Bumped five GitHub Actions pins in ghcr-publish.yml to latest within same major (setup-buildx v4.4.1, login v4.8.0, metadata v6.2.0, build-push v7.4.0, cosign v4.1.4). No breaking changes found.

### Changed
- 2026-11-28: Hardened shell strict mode in `bin/entrypoint.sh` and `bin/healthcheck.sh` (`set -eu` plus `${VAR:-}` default guards) per Defensive Shell Protocol. No firewall/routing logic changed. All infra pins verified current (Tailscale v1.104.7, WARP 2026.8.2115.0, mihomo v1.19.34, GHA pins at latest in major); `actions/checkout` v6→v7 major bump deferred.
