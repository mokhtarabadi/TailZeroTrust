# Task 10: Remove extra proxy stacks

**File:** `tasks/completed/10-remove-extra-proxies.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-07T16:01:25Z
**Submitted:** 2026-12-07T15:47:14Z
**Started:** 2026-12-07T14:51:38Z

## Goal

Remove the separate usque WARP proxy and mihomo from the container and the project. Keep only the official Cloudflare WARP client (now optional via `WARP_ENABLE`) and Tailscale, then rebuild and bring the container back up healthy. With `WARP_ENABLE=0`, Tailscale exit-node peers route directly through Docker's network.

## Manager's Notes

Autopilot locked by the Manager. The container was down on entry. The approved plan is: create this task, remove usque and mihomo from build, entrypoint, healthcheck, compose, environment and docs, delete their runtime/config files, restore only the official WARP and Tailscale stack, add `WARP_ENABLE` so WARP can be disabled with direct Docker egress, run QA and review, then close and bring up the latest image.

## Local TODOs

- [x] Remove mihomo and usque from Dockerfile and compose
- [x] Remove their startup, healthcheck and firewall logic
- [x] Remove env vars, config files and runtime state
- [x] Update README, CHANGELOG and living folder docs
- [x] Add WARP_ENABLE switch and direct Docker egress path
- [x] Rebuild and bring container up
- [x] Verify official WARP and Tailscale only, in both WARP modes
- [ ] Run QA and review

## Acceptance Criteria

- [x] No mihomo or usque references remain in tracked project files except historical ADR, task and CHANGELOG entries.
- [x] Only ports 41642/41641 remain published; port 7890 and 8086 are gone.
- [x] Only official `warp-svc` and Tailscale processes run in the container when WARP is enabled.
- [x] Healthcheck passes without proxy probes in both modes.
- [x] `WARP_ENABLE=1` starts official WARP and preserves WARP egress.
- [x] `WARP_ENABLE=0` skips WARP and forwards exit-node traffic through Docker's interface with masquerading.
- [x] `CHANGELOG.md`, `README.md`, `bin/README.md` and `bin/DECISIONS.md` reflect the final stack.
- [x] No ZAC violation.

## Verification Evidence

- **Test command:** `shellcheck bin/entrypoint.sh bin/healthcheck.sh`
- **Expected result:** no findings.
- **Actual result:** no findings.
- **Exit code:** 0

- **Test command:** `rtk test docker compose build`
- **Expected result:** local image builds without mihomo or usque.
- **Actual result:** image `tailzerotrust:local` built with only WARP and Tailscale.
- **Exit code:** 0

- **Test command:** `rtk test docker compose up -d --force-recreate`
- **Expected result:** container starts healthy and publishes only Tailscale UDP.
- **Actual result:** container `tailzerotrust` healthy; ports `41642->41641/udp` only.
- **Exit code:** 0

- **Test command:** `docker exec tailzerotrust /tailzerotrust/healthcheck.sh`
- **Expected result:** exit 0 in both WARP modes.
- **Actual result:** exit 0 with `Tailscale health endpoint returned response code: 200` in both modes.
- **Exit code:** 0

- **Test command:** `docker exec tailzerotrust sh -c 'ps -eo comm | sort -u | grep -E "warp|mihomo|usque|tailscale"'`
- **Expected result with `WARP_ENABLE=1`:** only `warp-svc` and `tailscaled`.
- **Actual result:** `tailscaled`, `warp-svc`; no mihomo or usque.
- **Exit code:** 0

- **Test command:** `docker exec tailzerotrust curl -fsS https://www.cloudflare.com/cdn-cgi/trace`
- **Expected result with `WARP_ENABLE=1`:** `warp=on`.
- **Actual result:** `ip=2a09:bac1:27c0:48::3db:39`, `warp=on`.
- **Exit code:** 0

- **Test command:** direct-mode process, NAT and source-bound trace with `WARP_ENABLE=0`
- **Expected result:** no WARP process, tailnet-to-Docker masquerade rules, direct egress.
- **Actual result:** only `tailscaled` ran; `tg-postrouting` contained `-i tailscale0 -o eth0 -j MASQUERADE` and `-s 100.64.0.0/10 -o eth0 -j MASQUERADE`; source-bound trace returned `ip=194.76.154.73`, `warp=off`.
- **Exit code:** 0

- **Test command:** `rtk test docker compose config -q`
- **Expected result:** compose file valid.
- **Actual result:** valid.
- **Exit code:** 0

> Stack skill skip record: repo root `/home/mohammad/TailZeroTrust`; marker scan list `build.gradle.kts`, `pyproject.toml`, `package.json`, `vite.config.*`, `nest-cli.json`, `prisma/schema.prisma`; matched skills list empty; reason phrase: infrastructure-only Docker and shell change with no application stack marker.

> Assumption A1: "completely remove mihomo" includes renaming the image, container and default Tailscale hostname to drop the suffix. A2: a fresh `TS_AUTHKEY` was required because `state/` was empty and the old key was invalid; it was supplied through the secret card and is stored only in gitignored `.env`. A3: direct-mode verification used a tailnet source address bound with `--interface 100.115.180.96`; binding to the `tailscale0` device itself forces traffic into the Tailscale TUN and is not representative.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Execution Log & Reasoning

Autopilot was locked by the Manager. The container was down and `state/` was missing on entry; the tracked `state/.gitignore` placeholder was restored. Removing the proxy stacks involved deleting their binaries, configs, env switches, ports, firewall exceptions, health probes, workflow and docs. The image, container and default Tailscale hostname were renamed to drop the `mihomo` suffix. `WARP_ENABLE` was added as a runtime switch: when `0`, startup skips WARP entirely, installs direct `tailscale0` to Docker-interface forwarding and masquerading, and the healthcheck skips WARP. Historical ADRs and CHANGELOG entries retain the old names as history only.

## Risk & Rollback

- **Risk:** Removing proxy firewall chains could break official WARP or Tailscale traffic.
- **Rollback plan:** Restore the previous Dockerfile, compose, entrypoint and healthcheck from git history and rebuild.

## Factual Git Diff

QA and review chain completed 2026-12-07: QA Engineer returned QA_PASSED. Code Reviewer returned APPROVED. Both turns were chained directly under task id 10. The task remains in qa pending the Manager's exact closure phrase. ZAC held: no commit or push.

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `f45ffdcb2fb1251d40ad03765d28ba077f777ec6`
<!-- END_GIT_DIFF -->
