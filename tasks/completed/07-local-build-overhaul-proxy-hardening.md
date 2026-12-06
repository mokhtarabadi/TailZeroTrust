# Task 07: Local-build overhaul and proxy hardening

**File:** `tasks/completed/07-local-build-overhaul-proxy-hardening.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-06T16:16:02Z
**Submitted:** 2026-12-06T13:52:55Z
**Started:** 2026-12-06T13:26:00Z

## Goal

Remove the dependency on the upstream `ghcr.io/eurocruz/tailzerotrust` image and build every runtime component locally from an Ubuntu 24.04 base, then clean up upstream-only hooks and harden the existing mihomo DIRECT proxy setup.

## Manager's Notes

Clarified decisions from the Manager:

- Base image: Ubuntu 24.04. WARP has an official apt package there, so no glibc or deb-extraction shims are needed.
- Build model: standard base plus official downloads at `docker build` time. Drop the upstream base image and the `bin/bootstrap-base.sh` bootstrap step. No fully offline vendoring.
- Proxy scope: harden the current DIRECT setup. Do not introduce mihomo TUN mode or a full rule/DNS policy engine.
- Cleanup: remove `bin/bootstrap-base.sh`, the legacy `workflow_call` hook in the publish workflow, and stale references to the upstream image or bootstrap step.
- Kanban: this work is tracked in this task file.

Fresh dependency facts gathered with blowsh before planning:

- Cloudflare documents `apt install cloudflare-warp` from `pkg.cloudflareclient.com` for Ubuntu/Debian. MASQUE is now the default tunnel protocol; WireGuard is selectable via `warp-cli tunnel protocol set WireGuard`. Source: Cloudflare WARP Linux docs; Cloudflare One stable downloads page, 2026-12-01.
- Tailscale latest release is v1.106.4, published 2026-12-04 (GitHub releases API). The three patches in `tailscale-patches/` target v1.106.3 and need review or rebase if the version is bumped.
- mihomo latest release is v1.19.34, published 2026-11-11 (GitHub releases API), already the pinned version in the Dockerfile.

## Local TODOs

- [x] Initial codebase exploration and context map
- [x] Decide and record how WARP, Tailscale (with the three patches), and mihomo are installed from official sources inside the image
- [x] Rewrite the Dockerfile to build from `ubuntu:24.04` with no upstream image dependency
- [x] Remove `bin/bootstrap-base.sh` and every reference to it in README and CI
- [x] Remove the legacy `workflow_call` hook from the GHCR publish workflow
- [x] Harden the mihomo DIRECT setup: config, exposure, health probe, and trace verification
- [x] Update sibling `bin/README.md` and `bin/DECISIONS.md` if runtime contracts change
- [x] Update `README.md`, `.env.example`, and `CHANGELOG.md`
- [x] Verify with a local image build and runtime healthcheck/trace
- [x] Verify functionality

## Acceptance Criteria

- [x] `Dockerfile` builds from `ubuntu:24.04` and contains no reference to `tailzerotrust-base:local` or the upstream `ghcr.io/eurocruz` image.
- [x] WARP, Tailscale, and mihomo are installed from official sources during `docker build`, and the three Tailscale patches apply cleanly to the chosen version.
- [x] `bin/bootstrap-base.sh` is removed and no README, workflow, or script references it.
- [x] The legacy `workflow_call` hook is removed from the publish workflow while its other triggers remain intact.
- [x] The mihomo DIRECT egress keeps `warp=on` on a trace through port 7890, and its health probe is enforced.
- [x] `bin/README.md`, `bin/DECISIONS.md`, `README.md`, `.env.example`, and `CHANGELOG.md` reflect the final behavior.
- [x] No ZAC violation: no `git add`, `git commit`, `git checkout`, or `git push` was executed.

## Verification Evidence

- **Test command:** `rtk test docker compose build`
- **Expected result:** image builds from `ubuntu:24.04` with no upstream image or bootstrap step, exit code 0.
- **Actual result:** image `tailzerotrust-mihomo:local` built; all three patches applied with `git apply --check` during the build.
- **Exit code:** 0

- **Test command:** `rtk test docker compose up -d`
- **Expected result:** container starts with the local image.
- **Actual result:** container `tailzerotrust-mihomo` recreated and started.
- **Exit code:** 0

- **Test command:** `rtk test docker exec tailzerotrust-mihomo /tailzerotrust/healthcheck.sh`
- **Expected result:** healthcheck exits 0.
- **Actual result:** exit 0; Tailscale health endpoint returned 200.
- **Exit code:** 0

- **Test command:** `rtk test docker exec tailzerotrust-mihomo curl -fsS -x http://127.0.0.1:7890 https://www.cloudflare.com/cdn-cgi/trace`
- **Expected result:** trace contains `warp=on`.
- **Actual result:** trace contains `warp=on`, `gateway=off`, `kex=X25519`.
- **Exit code:** 0

- **Test command:** `shellcheck bin/entrypoint.sh bin/healthcheck.sh`
- **Expected result:** no findings.
- **Actual result:** no findings.
- **Exit code:** 0

- **Test command:** `grep -n 'FROM ubuntu:24.04' Dockerfile; grep -n 'HEALTHCHECK' Dockerfile; grep -n 'healthcheck:' docker-compose.yml; grep -rn 'bootstrap-base\|tailzerotrust-base\|eurocruz\|workflow_call\|inputs.ref\|inputs.version' Dockerfile docker-compose.yml README.md .env.example bin .github/workflows CHANGELOG.md`
- **Expected result:** base and HEALTHCHECK lines present; stale refs only inside historical CHANGELOG entries.
- **Actual result:** `FROM ubuntu:24.04` at line 3, `HEALTHCHECK` at line 76, compose `healthcheck:` at line 34; stale names appear only in CHANGELOG history entries.
- **Exit code:** 0

- **Test command:** `lint_task_file tasks/in-progress/07-local-build-overhaul-proxy-hardening.md`
- **Expected result:** task file passes linting.
- **Actual result:** task file passed Task File linting after the `**File:**` header was synced to `tasks/in-progress/`.
- **Exit code:** 0

- **Test command:** `rtk test docker exec tailzerotrust-mihomo curl -6 -fsS -x http://[::1]:7890 https://www.cloudflare.com/cdn-cgi/trace`
- **Expected result:** IPv6 proxy egress shows `warp=on`.
- **Actual result:** trace contains `warp=on` through `http://[::1]:7890`; container has global IPv6 on `CloudflareWARP`.
- **Exit code:** 0

- **Test command:** `shellcheck bin/entrypoint.sh bin/healthcheck.sh`
- **Expected result:** no findings after the IPv6 probe was added.
- **Actual result:** no findings.
- **Exit code:** 0

> Scope addition 2026-12-06: Manager asked to enable IPv6 in mihomo too. Brain confirmed a minimal plan: set `ipv6: true`, keep DIRECT and port 7890, restart and verify both families. `mihomo-config.yaml` now uses `ipv6: true`; healthcheck.sh probes IPv4 and IPv6 traces; docs and ADR-004 updated. All gates above re-run green after the change.

> Stack skill skip record: repo root `/home/mohammad/TailZeroTrust`; marker scan list `build.gradle.kts`, `pyproject.toml`, `package.json`, `vite.config.*`, `nest-cli.json`, `prisma/schema.prisma`; matched skills list empty; reason phrase: infrastructure-only Docker and shell change with no application stack marker. The strict tooling gate is the base `rtk test` suite plus `lint_task_file`, both recorded above.

> Verification runner rule: the first verification run MUST use the `rtk test` prefix as recorded above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** the WARP apt package expects systemd and dbus; a locally built Ubuntu image may need manual `dbus-daemon` startup and a different service layout than the upstream base. Tailscale patches may not apply cleanly to v1.106.4. MASQUE default behavior may change the tunnel interface the firewall rules target.
- **Rollback plan:** keep the current `Dockerfile`, `bin/`, and workflow files in git history; revert the working tree to the upstream-base build by restoring those files, and rebuild with `bin/bootstrap-base.sh` from history if needed.

---

## Execution Log & Reasoning

_(The Hands: Manually log technical changes, file edits, and architectural reasoning here BEFORE calling the MCP tool)_

Plan origin: Software Architect plus Senior Programmer lightweight consult, 2026-12-06. Verdict: plan ready for Manager approval before implementation. Selected path: build Tailscale v1.106.4 from source and rebase the three patches, because the netmon and router exclusions are required in containers. Brainstorm: not required — single infrastructure domain with reversible git changes.

Plan steps from the Brain, verbatim:

A1: Replace base at Dockerfile#L1-L6 with ubuntu:24.04 and delete bootstrap comments. Remove bin/bootstrap-base.sh and all references to tailzerotrust-base:local.

A2: Install WARP from official apt repository during docker build. Start dbus-daemon and warp-svc manually without systemd and select WireGuard protocol.

A3: O1 builds Tailscale v1.106.4 from source and rebases three patches in tailscale-patches. O2 installs official Tailscale package and drops all three container fixes. Select O1 because netmon and router exclusions are required in containers.

A4: Keep mihomo pinned at Dockerfile#L9 to v1.19.34 and add checksum verification. Retain update.yml#L25-L33 auto-bump logic for future releases.

A5: Dockerfile#L21-L22 copies only entrypoint and never copies bin/healthcheck.sh. docker-compose.yml#L1-L33 defines no healthcheck block. Add explicit COPY and HEALTHCHECK plus compose probe to make repo script authoritative.

A6: Keep mihomo-config.yaml#L3-L13 in DIRECT mode with MATCH DIRECT and no proxies. Limit Dockerfile#L24 and docker-compose.yml#L25-L27 exposure to required proxy port only. Enforce container health probe and verify warp equals on through the proxy.

A7: Remove workflow_call block at ghcr-publish.yml#L18-L27 while keeping schedule push pull_request and dispatch triggers. Simplify checkout at ghcr-publish.yml#L48-L52 and version resolve at ghcr-publish.yml#L53-L60 to remove inputs. Hands must confirm bin/entrypoint.sh bin/healthcheck.sh bin/bootstrap-base.sh and bin/README.md before edits.

A8: Update README .env.example bin/README.md and bin/DECISIONS.md to describe local build and DIRECT proxy. Append dated ADR for Ubuntu base WARP Tailscale source and proxy hardening. Record Tailscale rebase result in tailscale-patches README and DECISIONS. Update CHANGELOG via Parse-Then-Append with local build summary.

A9: Run rtk test docker compose build and expect image build with exit zero. Run rtk test docker compose up -d and expect container startup. Run rtk test docker exec tailzerotrust-mihomo /tailzerotrust/healthcheck.sh and expect exit zero. Run rtk test docker exec tailzerotrust-mihomo curl -fsS -x http://127.0.0.1:7890 https://www.cloudflare.com/cdn-cgi/trace and expect warp on. Run shellcheck bin/entrypoint.sh bin/healthcheck.sh and expect no findings.

Brainstorm: not required — single infrastructure domain with reversible git changes.

Assumptions A1-A7 logged during implementation:

- A1: keep `set -eu` in both POSIX scripts instead of the emitted `set -euo pipefail`. Reason: `#!/bin/sh` is dash on Ubuntu, `pipefail` is not POSIX (ShellCheck SC3040), and `bin/DECISIONS.md` ADR-002 explicitly defers it.
- A2: retain the `41642:41641/udp` compose mapping. Reason: Tailscale exit nodes require UDP 41641; proxy hardening only narrows the TCP proxy surface.
- A3: build `containerboot` from Tailscale source alongside `tailscaled` and `tailscale`. Reason: `bin/entrypoint.sh:311` requires it and an Ubuntu base does not ship it.
- A4: install `nftables`, `ipcalc`, `ethtool`, and `procps` in the image. Reason: `bin/healthcheck.sh:20-31` uses `nft`, `bin/entrypoint.sh:131` uses `ipcalc`, line 49 uses `ethtool`, and pidof guards use `procps`.
- A5: verify mihomo with the GitHub API digest `sha256:223fab877e5795ce780ba39902e5f0b1113c1256ae244a7160f1165e017e9ccc` instead of a `checksums.txt` file. Reason: blowsh confirmed the release has no `checksums.txt` asset (HTTP 404); the digest comes from the GitHub releases API for v1.19.34.
- A6: delete `bin/bootstrap-base.sh` with a single shell `rm`. Reason: the tool surface has no native file-delete tool; no other file is touched by shell.
- A7: apply the WireGuard protocol override only in consumer WARP mode. Reason: Zero Trust MDM and connector mode own the protocol setting; overriding them would break enrollment.

Blueprint defects corrected before edits: the emitted Dockerfile contained a literal `COPY_PLACEHOLDER_NOTE` inside a `RUN` and placed `COPY tailscale-patches/` after the `RUN` that consumes it. Both were corrected in the written Dockerfile, and the correction is recorded here.

Fresh verification facts: WARP apt suite `noble` exists (pkg.cloudflareclient.com/dists/noble/Release, fetched 2026-12-06). Tailscale v1.106.4 `go.mod` declares `go 1.27.4` with no `toolchain` directive.

## Factual Git Diff

Finalization state 2026-12-06: `lint_task_file` passed, `custom_context_qa_transition` moved this file to `tasks/qa/`, staged the 13 modified files, synced the `**File:**` header, and injected the diff. The mandatory QA brain_turn was attempted three times under this task id with `include_diff=true` and then lean; all three returned `PROVIDER_ERROR` 502 (`BadGatewayError`, remote end closed without response). No QA verdict was produced, so the Code Reviewer turn was not invoked. ZAC held: no `git add`, `git commit`, `git checkout`, or `git push` was executed. Next action: retry the QA and reviewer chain when the provider recovers.

QA and review chain completed 2026-12-06 after the IPv6 scope addition: QA Engineer returned QA_PASSED ("Dual-stack warp=on probes, pinned digests, and clean build verified. No blocking defects remain."). Code Reviewer returned APPROVED ("Build overhaul approved... No blocking defects. Evidence covers build, health, traces, shellcheck."). Both turns were invoked directly under task id 07 with no Manager ferrying. The task stays in tasks/qa/ pending the explicit closure approval word; ZAC held throughout.

Autopilot locked for this task on 2026-12-06 by Manager instruction. QA and Code Reviewer are complete (QA_PASSED, APPROVED); closure still requires the Manager's explicit "Approved for closure" or "Close task" phrase and is never performed autonomously.

Closed 2026-12-06 on the Manager's exact approval phrase "Approved for closure" delivered through the closure-approval question tool. Autopilot was locked for this task; QA_PASSED and APPROVED were recorded, all verification gates were green, and no commit or push was performed by the Hands outside the approved closure tool.

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `6b6e137a1f9cb024db4e72ea7b3b0eb1ba8a409a`
<!-- END_GIT_DIFF -->
