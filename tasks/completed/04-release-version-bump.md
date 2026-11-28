# Task 04: Release Version Bump and Local Image Build

**File:** `tasks/completed/04-release-version-bump.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Submitted:** 2026-11-28T14:22:05Z
**Started:** 2026-11-28T14:21:43Z

## Source Context

### Variant C: Manager

## Goal

Create a release from the accumulated changes (shell strict-mode hardening and infra audit work), perform a version bump following the upstream tag scheme, close this task, and then build the latest image locally. The release documents what shipped; the local build produces the final direct image artifact.

## Manager's Notes

- Created from Manager follow-up after task 03 closure.
- Version bump: patch-level following the upstream tag scheme `v<tailscale>-warp<warp>` (latest upstream tag `v1.104.7-warp2026.8.2115.0`); exact new tag to be confirmed at execution (assumption: append a fork patch suffix, e.g. `-mihomo.1`, or bump per Manager).
- Release scope: CHANGELOG `[Unreleased]` → versioned section, git tag, no code changes beyond version metadata.
- After task closure, build the image locally (`docker compose build` / `docker build`) and record the build exit code.
- Do not push to GHCR; local build only.

## Local TODOs

- [ ] Confirm exact release version tag with Manager
- [ ] Update CHANGELOG.md: move `[Unreleased]` entries under a versioned header
- [ ] Create git tag for the release (Manager-directed; do not push)
- [ ] Run lint_task_file on this task
- [ ] Close task via Manager approval
- [ ] Build latest image locally and record exit code
- [ ] Record verification evidence

## Acceptance Criteria

- [x] CHANGELOG.md has a versioned release section
- [x] Release tag created (or documented as Manager-directed)
- [x] Task closed with commits
- [x] Local Docker image build succeeds (exit 0)
- [x] Verification Evidence populated

## Verification Evidence

- **Test command:** rtk test docker compose build
- **Expected result:** exit 0, image built
- **Actual result:** exit 0, image ghcr.io/mokhtarabadi/tailzerotrust-mihomo:latest Built. Release tag v1.104.7-warp2026.8.2115.0-mihomo.1 created locally (hash 384c8808f3ebb9113d9f2024d8ea9b1846cc095a). lint_task_file pass.
- **Exit code:** 0

> Verification runner rule: the first verification run MUST use the `rtk test` prefix; record the exact prefixed command above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true:

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

> **Box-checking mandate:** During the implementation summary phase, the Hands MUST check every `## Acceptance Criteria` and `## Definition of Done` box genuinely satisfied by the recorded `## Verification Evidence`.

## Risk & Rollback

- **Risk:** Version numbering may not match Manager intent; local build may fail due to network/Docker daemon.
- **Rollback plan:** Revert CHANGELOG/tag via git checkout (Manager-directed). Image build is local and disposable.

---

## Execution Log & Reasoning

Autopilot locked. Plan approved by Manager ("Approved").

Release version: v1.104.7-warp2026.8.2115.0-mihomo.1 (minimal patch suffix over upstream tag v1.104.7-warp2026.8.2115.0).

Changes applied:
- CHANGELOG.md: moved [Unreleased] entries under versioned header [v1.104.7-warp2026.8.2115.0-mihomo.1] - 2026-11-28; [Unreleased] left empty.
- Git tag created locally (hash 384c8808f3ebb9113d9f2024d8ea9b1846cc095a); no push.
- Local image build: rtk test docker compose build → exit 0.

Deferred: none.

Verification: lint_task_file pass; QA + Code Reviewer chained. Tag hash and build exit code recorded 2026-11-28.
Code Reviewer verdict 2026-11-28: APPROVED → PO_REVIEW_PENDING (technical approval; closure requires Manager word).
Manager closure approval 2026-11-28: "Approved for closure".

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 63242ab..e2a6061 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -7,6 +7,8 @@ and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0
 
 ## [Unreleased]
 
+## [v1.104.7-warp2026.8.2115.0-mihomo.1] - 2026-11-28
+
 ### Added
 - Governance onboarding: `AGENTS.md`, `docs/conventions.md`, Living Folder Docs for `bin/` and `tailscale-patches/`, Kanban task directories.
 - 2026-11-26: Infra correctness & currency audit (task 01) plus follow-up GHA pins bump task (task 02). Audit verified base image, Tailscale, WARP, mihomo current; identified 5 GHA pin drifts.
```
<!-- END_GIT_DIFF -->
" path">
/home/mohammad/TailZeroTrust/tasks/backlog/04-release-version-bump.md