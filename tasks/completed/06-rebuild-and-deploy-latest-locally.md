# Task 06: Rebuild and Deploy Latest TailZeroTrust Locally

**File:** `tasks/completed/06-rebuild-and-deploy-latest-locally.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-04T08:55:07Z
**Submitted:** 2026-12-04T08:50:40Z
**Started:** 2026-12-04T08:49:18Z
**Estimate:** 1h
**Depends on:** 05
**Milestone:** local-deploy

## Source Context

### Variant C: Manager

## Goal

Rebuild the latest TailZeroTrust image locally and deploy the full stack with the current `.env` configuration. Verify container health, WARP connectivity, Tailscale login, and mihomo proxy readiness. Do not commit, close, or push without explicit Manager approval.

## Manager's Notes

- Manager request: "re build and deploy all latest things locally"
- Autopilot remains locked from prior approval.
- Use local self-contained build path (`bin/bootstrap-base.sh` if needed, then `docker compose build`).
- Preserve host bind mounts `./state` and `./warp` and `env_file: .env`.
- Record fresh verification evidence with exact commands and exit codes.

## Local TODOs

- [x] Confirm repo state and required local base image.
- [x] Rebuild latest image locally.
- [x] Deploy/recreate stack with current env.
- [x] Verify container health, WARP, Tailscale, and mihomo.
- [x] Record verification evidence and hand off to QA/review via `brain_turn`.

## Acceptance Criteria

- [x] Local image builds successfully with exit code 0.
- [x] Stack recreates and becomes healthy with exit code 0.
- [x] WARP status is Connected/healthy.
- [x] Tailscale status shows the expected node logged in.
- [x] Verification evidence is recorded in this task file.

## Verification Evidence

- **Test command:** rtk test docker compose config -q
- **Expected result:** compose config valid and stack healthy after recreate.
- **Actual result:** `docker compose config -q` exit 0; `docker compose --env-file /dev/null config -q` exit 0; `docker compose build` exit 0 (`tailzerotrust-mihomo:local`); `docker compose up -d --force-recreate` exit 0; `docker compose ps` exit 0 (`Up 15 seconds (healthy)`); `docker logs --tail 100 tailzerotrust-mihomo` exit 0 (no fatal startup error); `docker exec ... warp-cli --accept-tos status` exit 0 (`Connected`, `Network: healthy`); `docker exec ... tailscale status` exit 0 (`warp-exit-mihomo` logged in, offers exit node); `docker inspect ... Health.Status` exit 0 (`healthy`); `curl -x http://127.0.0.1:7890 https://www.cloudflare.com/cdn-cgi/trace` exit 0 (`ip=104.28.211.192`, `warp=on`).
- **Exit code:** 0

## Definition of Done

The task is NOT done unless ALL of the following are true:

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Recreate may interrupt current tailnet connectivity briefly; stale local base image could break build.
- **Rollback plan:** Keep previous container image/state intact; if deploy fails, inspect logs and revert compose/env changes (Manager-directed). Runtime data in `state/` and `warp/` is preserved.

## Execution Log & Reasoning

Autopilot locked. Rebuild/deploy executed locally with existing local base `tailzerotrust-base:local` and compose image `tailzerotrust-mihomo:local`.

- `docker compose config -q` exit 0.
- `docker compose --env-file /dev/null config -q` exit 0.
- `docker compose build` exit 0 (cached layers, image built/tagged `tailzerotrust-mihomo:local`).
- `docker compose up -d --force-recreate` exit 0; container recreated and started.
- `sleep 15` exit 0.
- `docker compose ps` exit 0: `tailzerotrust-mihomo` Up 15 seconds (healthy), ports 7890/tcp and 41642->41641/udp.
- `docker logs --tail 100 tailzerotrust-mihomo` exit 0: normal mihomo/Tailscale traffic, no fatal startup error.
- `docker exec tailzerotrust-mihomo sh -c 'warp-cli --accept-tos status'` exit 0: `Connected`, `Network: healthy`.
- `docker exec tailzerotrust-mihomo tailscale status` exit 0: `warp-exit-mihomo` logged in, offers exit node.
- `docker inspect tailzerotrust-mihomo --format '{{.State.Health.Status}}'` exit 0: `healthy`.
- `curl -fsS --max-time 10 -x http://127.0.0.1:7890 https://www.cloudflare.com/cdn-cgi/trace | grep -E 'warp=|ip='` exit 0: `ip=104.28.211.192`, `warp=on`.

No code changes were required for this deploy task; only task tracking and verification evidence were recorded.

- **Closure approval (2026-12-04)**: Manager answered exactly `Approved for closure` to the relayed Code Reviewer PO_REVIEW_PENDING question. Lint output: `✅ /home/mohammad/TailZeroTrust/tasks/qa/06-rebuild-and-deploy-latest-locally.md passed Task File linting.` Closing via the required closure path.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `6d1bbe020411ebbd4aa5794e00c9010390585a5c`
<!-- END_GIT_DIFF -->