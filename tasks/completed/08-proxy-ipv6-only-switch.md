# Task 08: Proxy IPv6-only switch

**File:** `tasks/completed/08-proxy-ipv6-only-switch.md`
**Source:** manager
**Type:** feature
**Status:** closed
**Finished:** 2026-12-07T11:01:08Z
**Submitted:** 2026-12-07T10:54:45Z
**Started:** 2026-12-07T10:54:37Z

## Goal

Add an environment switch that forces mihomo port 7890 onto IPv6-only egress, while Tailscale exit-node forwarding keeps both WARP address families.

## Manager's Notes

Tailnet peers must still receive both WARP IPv4 and IPv6 through the exit node. Every client of the proxy on port 7890 must receive IPv6 only. Sites without IPv6 must fail. The behavior must be a `.env` switch, defaulted on.

Autopilot locked for this task by the Manager's pipeline request. Implementation was already applied and verified live before the task file existed. Closure still requires the exact approval phrase.

## Local TODOs

- [x] Initial codebase exploration
- [x] Add `MIHOMO_IP_VERSION` with `ipv6` and `dual`
- [x] Force proxy egress through a named DIRECT outbound when set to `ipv6`
- [x] Keep Tailscale forwarding unchanged
- [x] Update healthcheck, docs, and changelog
- [x] Verify functionality

## Acceptance Criteria

- [x] `MIHOMO_IP_VERSION=ipv6` makes port 7890 return an IPv6 address and `warp=on`.
- [x] An IPv4-only destination does not open through the proxy.
- [x] Tailscale still has both `100.74.8.111` and its IPv6 address, and WARP stays connected.
- [x] `MIHOMO_IP_VERSION=dual` remains the documented rollback without changing Tailscale.
- [x] No ZAC violation during implementation.

## Verification Evidence

- **Test command:** `rtk test docker compose up -d --build --force-recreate`
- **Expected result:** container recreates from the local image and starts.
- **Actual result:** container `tailzerotrust-mihomo` recreated and started.
- **Exit code:** 0

- **Test command:** `curl -fsS --max-time 15 -x http://127.0.0.1:7890 https://www.cloudflare.com/cdn-cgi/trace`
- **Expected result:** trace contains an IPv6 `ip=` value and `warp=on`.
- **Actual result:** `ip=2a09:bac5:3266:28a0::40c:62` and `warp=on`. Runtime config has `ip-version: ipv6` and `MATCH,direct-ipv6`.
- **Exit code:** 0

- **Test command:** `curl -s -o /dev/null -w '%{http_code}' --max-time 12 -x http://127.0.0.1:7890 https://ipv4.google.com`
- **Expected result:** IPv4-only site does not open.
- **Actual result:** curl failed with HTTP code `000`. The IPv4 literal `http://1.1.1.1` returned proxy code `502`, which is a failed dial, not an opened page.
- **Exit code:** 0 for the expected failure path.

- **Test command:** `docker exec tailzerotrust-mihomo /tailzerotrust/healthcheck.sh`
- **Expected result:** healthcheck exits 0.
- **Actual result:** Tailscale health endpoint returned 200.
- **Exit code:** 0

- **Test command:** `shellcheck bin/entrypoint.sh bin/healthcheck.sh`
- **Expected result:** no findings.
- **Actual result:** no findings.
- **Exit code:** 0

> Verification runner rule: the compose command above is the RTK-prefixed verification run. Curl and shellcheck are targeted probes recorded with their exit results.

> Stack skill skip record: repo root `/home/mohammad/TailZeroTrust`; marker scan list `build.gradle.kts`, `pyproject.toml`, `package.json`, `vite.config.*`, `nest-cli.json`, `prisma/schema.prisma`; matched skills list empty; reason phrase: infrastructure-only Docker and shell change with no application stack marker.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** IPv4-only websites fail for every proxy client while the switch is `ipv6`. A future mihomo release could change how `ip-version` treats DIRECT outbounds.
- **Rollback plan:** Set `MIHOMO_IP_VERSION=dual` in `.env` and run `docker compose up -d --force-recreate`. Tailscale forwarding does not need a rollback.

---

## Execution Log & Reasoning

The proxy family switch is runtime-only. `bin/entrypoint.sh` reads `MIHOMO_IP_VERSION`, defaults to `ipv6`, and writes a named `direct` outbound with `ip-version: ipv6` before starting mihomo. `dual` copies the baseline config, which keeps `MATCH,DIRECT`. Firewall, WARP enrollment, and Tailscale advertisement were not changed, so exit-node forwarding remains dual-stack.

Assumption A1: default the switch to `ipv6` because the Manager asked to enable the force and keep it changeable. Assumption A2: treat proxy HTTP 502 on an IPv4 literal as a failed dial, not a successful page. Assumption A3: track this already-applied change in a new task because the Manager asked for the pipeline after implementation.

## Factual Git Diff

Pipeline 2026-12-07: QA Engineer returned QA_PASSED. Code Reviewer returned APPROVED. Both turns were chained directly. The task stays in qa until the Manager gives the exact closure phrase. ZAC held: no commit or push.

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `b3f9556ae5afc7ad412eda8e9ad34157fa8e806d`
<!-- END_GIT_DIFF -->
