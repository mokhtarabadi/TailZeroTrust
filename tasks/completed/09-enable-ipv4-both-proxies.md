# Task 09: Enable IPv4 on both proxies

**File:** `tasks/completed/09-enable-ipv4-both-proxies.md`
**Source:** manager
**Type:** feature
**Status:** closed
**Finished:** 2026-12-07T12:11:20Z
**Submitted:** 2026-12-07T11:50:03Z
**Started:** 2026-12-07T11:46:02Z

## Goal

Enable IPv4 egress for both the mihomo proxy on port 7890 and the separate usque WARP proxy on port 8086, using `.env` switches and leaving Tailscale exit-node forwarding untouched.

## Manager's Notes

Autopilot locked for this task. The Manager's instruction is the approved plan: enable IPv4 for both proxies, create a Kanban task, and run the QA and review pipeline. Confirmation of the exact target values comes from the current `.env`, which has `MIHOMO_IP_VERSION=ipv6` and `USQUE_ENABLE=1`.

## Local TODOs

- [x] Add an env switch for usque IP version
- [x] Set mihomo to dual-stack
- [x] Set usque to dual-stack by default in `.env`
- [x] Verify IPv4 and IPv6 traces on both proxies
- [ ] Run lint, QA, and review

## Acceptance Criteria

- [x] `MIHOMO_IP_VERSION=dual` makes port 7890 return IPv4 and IPv6 `warp=on` traces.
- [x] A usque env switch selects `dual`, `ipv4`, or `ipv6`.
- [x] The usque proxy on 8086 returns both an IPv4 and an IPv6 `warp=on` trace when set to `dual`.
- [x] Tailscale still offers the exit node on both families.
- [x] No ZAC violation.

## Verification Evidence

- **Test command:** `shellcheck bin/entrypoint.sh bin/healthcheck.sh`
- **Expected result:** no findings.
- **Actual result:** no findings.
- **Exit code:** 0

- **Test command:** `rtk test docker compose up -d --build --force-recreate`
- **Expected result:** container rebuilds and starts with dual-stack defaults.
- **Actual result:** image built; container recreated and started.
- **Exit code:** 0

- **Test command:** `curl -k -fsS --max-time 15 -x http://127.0.0.1:7890 https://1.1.1.1/cdn-cgi/trace`
- **Expected result:** IPv4 egress through mihomo with `warp=on`.
- **Actual result:** `ip=104.28.243.187`, `warp=on`.
- **Exit code:** 0

- **Test command:** `curl -k -fsS --max-time 20 -x http://127.0.0.1:8086 https://1.1.1.1/cdn-cgi/trace`
- **Expected result:** IPv4 egress through usque with `warp=on`.
- **Actual result:** `ip=104.28.243.190`, `warp=on`.
- **Exit code:** 0

- **Test command:** hostname traces through both proxies
- **Expected result:** IPv6 `warp=on` traces remain available.
- **Actual result:** mihomo `ip=2a09:bac5:3264:14dc::214:89`, usque `ip=2a09:bac1:27e0:48::216:34`, both `warp=on`.
- **Exit code:** 0

- **Test command:** `docker exec tailzerotrust-mihomo /tailzerotrust/healthcheck.sh`
- **Expected result:** healthcheck exits 0.
- **Actual result:** Tailscale health endpoint returned 200.
- **Exit code:** 0

> Stack skill skip record: repo root `/home/mohammad/TailZeroTrust`; marker scan list `build.gradle.kts`, `pyproject.toml`, `package.json`, `vite.config.*`, `nest-cli.json`, `prisma/schema.prisma`; matched skills list empty; reason phrase: infrastructure-only Docker and shell change with no application stack marker.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** usque may still prefer its IPv6 endpoint; if `ip route get` shows the MASQUE endpoint entering `CloudflareWARP`, the proxy will hang.
- **Rollback plan:** Restore `MIHOMO_IP_VERSION=ipv6`, set `USQUE_IP_VERSION=ipv6`, and recreate the container.

## Execution Log & Reasoning

Assumption A1: "enable IPv4 for both" means dual-stack, not IPv4-only. It preserves the IPv6 work and restores IPv4-only sites. Assumption A2: usque's `-S` disables tunnel IPv6 (IPv4 only) and `-F` disables tunnel IPv4 (IPv6 only); `dual` passes no family flag. Assumption A3: pin the MASQUE endpoint with an ip rule at preference 5200 into the main table; route replacement alone was insufficient because WARP table 65743 captured the endpoint.

The healthcheck probes usque for both families in dual mode using `getent` and `curl --resolve`. The mihomo healthcheck skips the IPv4-failure assertion when `MIHOMO_IP_VERSION=dual`.

## Factual Git Diff

QA rerun fixes 2026-12-07: F1 compose fallback changed from `ipv6` to `dual`; F2 mihomo dual mode now probes IPv4 literal `https://1.1.1.1/cdn-cgi/trace` in healthcheck; F3 usque source pinned to commit `6aa03fc97d12848dce34eedbd187fb1077b5d1ea` with sha256 `ac5224f39a8d23a50d7318955ff8ef24b54d4cb49316c0df17cb3d265685d2e2`. Verification after fixes is recorded below.

QA and review chain completed 2026-12-07: QA Engineer returned QA_PASSED after the stale-diff issue was resolved and the usque IPv4 health probe was added. Code Reviewer returned APPROVED. Both turns were chained directly under task id 09. The task remains in qa pending the Manager's exact closure phrase. ZAC held.

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `eea95780980a2f4ba82c158bebce099cb93df756`
<!-- END_GIT_DIFF -->
