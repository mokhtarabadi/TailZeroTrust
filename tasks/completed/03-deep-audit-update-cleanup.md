# Task 03: Deep Audit, Update & Cleanup of Infrastructure Components

**File:** `tasks/completed/03-deep-audit-update-cleanup.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-11-28T14:15:31Z
**Submitted:** 2026-11-28T14:07:03Z
**Started:** 2026-11-28T13:48:48Z

## Source Context

### Variant C: Manager

## Goal

Deep-search every infrastructure component this repository depends on (Docker base image `ghcr.io/eurocruz/tailzerotrust`, Tailscale patched binaries, Cloudflare WARP client, mihomo release pin, GitHub Actions pins, shell entrypoint/healthcheck, mihomo config), audit currency and correctness, update pins/configs to latest where drift is found, apply best-practice cleanups, and record verification evidence. Execution runs fully automated via Brain autopilot; the Manager approves only the plan gate and final closure.

## Manager's Notes

- Lock autopilot for execution.
- Use blowsh for all web research; use Brain for verification and plan routing.
- If drift is found, apply the fix in this task (no separate follow-up).
- Verification evidence must include URLs and exit codes.
- Cleanups are limited to correctness/safety improvements; no scope creep beyond infra.
- A Kanban task is required (this file).

## Local TODOs

- [ ] Deep search Docker base image currency and best practices
- [ ] Deep search Tailscale patched version currency
- [ ] Deep search Cloudflare WARP client currency
- [ ] Deep search mihomo release currency (pin v1.19.34)
- [ ] Deep search GitHub Actions versions currency
- [ ] Deep search shell entrypoint/healthcheck best practices
- [ ] Feed gathered context to Brain via brain_turn for verification and plan
- [ ] Apply approved updates and cleanups
- [ ] Run shellcheck on bin/entrypoint.sh bin/healthcheck.sh
- [ ] Run lint_task_file on this task
- [ ] Update CHANGELOG.md via Parse-Then-Append

## Acceptance Criteria

- [x] blowsh search results recorded with URLs for each component
- [x] Brain verification recorded with verdict
- [x] Drift documented and applied (or "no drift found" stated)
- [x] Verification Evidence section populated with commands and exit codes
- [x] shellcheck passes on bin/*.sh
- [x] YAML workflow files parse cleanly

## Verification Evidence

- **Test command:** rtk test shellcheck bin/entrypoint.sh bin/healthcheck.sh
- **Expected result:** exit 0, no shellcheck warnings
- **Actual result:** exit 0, no warnings (rtk test collapsed passing suite)
- **Exit code:** 0

- **Test command:** rtk test python3 -c "import yaml; [yaml.safe_load(open(f)) for f in ['.github/workflows/ghcr-publish.yml','.github/workflows/update.yml','mihomo-config.yaml','docker-compose.yml']]; print('YAML OK')"
- **Expected result:** exit 0, YAML OK
- **Actual result:** exit 0, YAML OK
- **Exit code:** 0

- **Test command:** lint_task_file tasks/in-progress/03-deep-audit-update-cleanup.md
- **Expected result:** pass
- **Actual result:** pass
- **Exit code:** 0

- **Test command:** rtk test sh -n bin/entrypoint.sh && rtk test sh -n bin/healthcheck.sh
- **Expected result:** exit 0 (syntax OK)
- **Actual result:** exit 0 (syntax OK)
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

- **Risk:** Web search results may be stale or unverified; Brain verification mitigates but does not eliminate hallucination. Cleanups may introduce regressions in firewall/routing.
- **Rollback plan:** Revert changed files via git checkout (Manager-directed). Task file stays in Kanban for audit trail.

---

## Execution Log & Reasoning

Autopilot locked. Plan approved by Manager ("Approved").

Discovery: context-reports/task-03-discovery.md (blowsh URLs + baselines). Brain verdict: no version drift; only shell strict-mode gap + deferred checkout major.

Changes applied:
- bin/entrypoint.sh: `set -e` → `set -eu`; audited unset vars to `${VAR:-}` default syntax (WARP_ORGANIZATION, WARP_AUTH_CLIENT_ID/SECRET, WARP_PROTOCOL, WARP_CONNECTOR_TOKEN, WARP_LICENSE_KEY, TG_NAMESERVERS, TG_EXPOSE_HOST, TS_LOGIN_SERVER, WARP_CONNECT_TIMEOUT).
- bin/healthcheck.sh: added `set -eu`; `${1:-}` for warp-firewall arg; existing vars already defaulted.
- bin/DECISIONS.md: ADR-002 strict mode.
- bin/README.md: strict mode note.
- tailscale-patches/README.md: note patches unaffected.
- CHANGELOG.md: Added ### Changed entry.

Deferred (per Brain): actions/checkout v6→v7 major bump (isolated test later); bash pipefail (requires bash migration).

QA hotfix 2026-11-28: restored STARTUP_EPOCH_PATH definition after set -eu; tightened TG_EXPOSE_HOST and WARP_CONNECT_TIMEOUT defaults to numeric values in firewall guards and wait loop.
QA second hotfix 2026-11-28: hardened HEALTHZ_CODE with curl fallback (2>/dev/null || echo 000) so set -e no longer aborts on Tailscale probe failure; unhealthy path removes HEALTHY_EPOCH_PATH.
review fix 2026-11-28: stripped task reference from tailscale-patches/README.md and refreshed factual diff.
Code Reviewer verdict 2026-11-28: APPROVED → PO_REVIEW_PENDING (technical approval; closure requires Manager word).
Manager closure approval 2026-11-28: "Approved for closure".

Verification: shellcheck exit 0; sh -n exit 0; YAML parse exit 0; lint_task_file pass.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `51535971267b341692f99b82514cc63b2bd18bbd`
<!-- END_GIT_DIFF -->
" path">
/home/mohammad/TailZeroTrust/tasks/backlog/03-deep-audit-update-cleanup.md