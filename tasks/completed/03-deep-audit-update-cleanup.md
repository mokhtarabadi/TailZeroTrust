# Task 03: Deep Audit, Update & Cleanup of Infrastructure Components

**File:** `tasks/qa/03-deep-audit-update-cleanup.md`
**Source:** manager
**Type:** improvement
**Status:** in-progress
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

Verification: shellcheck exit 0; sh -n exit 0; YAML parse exit 0; lint_task_file pass.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index dde1ed2..63242ab 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -11,3 +11,6 @@ and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0
 - Governance onboarding: `AGENTS.md`, `docs/conventions.md`, Living Folder Docs for `bin/` and `tailscale-patches/`, Kanban task directories.
 - 2026-11-26: Infra correctness & currency audit (task 01) plus follow-up GHA pins bump task (task 02). Audit verified base image, Tailscale, WARP, mihomo current; identified 5 GHA pin drifts.
 - 2026-11-26: Bumped five GitHub Actions pins in ghcr-publish.yml to latest within same major (setup-buildx v4.4.1, login v4.8.0, metadata v6.2.0, build-push v7.4.0, cosign v4.1.4). No breaking changes found.
+
+### Changed
+- 2026-11-28: Hardened shell strict mode in `bin/entrypoint.sh` and `bin/healthcheck.sh` (`set -eu` plus `${VAR:-}` default guards) per Defensive Shell Protocol. No firewall/routing logic changed. All infra pins verified current (Tailscale v1.104.7, WARP 2026.8.2115.0, mihomo v1.19.34, GHA pins at latest in major); `actions/checkout` v6→v7 major bump deferred.
diff --git a/bin/DECISIONS.md b/bin/DECISIONS.md
index 9ccf7ca..7fcc78a 100644
--- a/bin/DECISIONS.md
+++ b/bin/DECISIONS.md
@@ -5,4 +5,13 @@
 - **Context:** Baseline documentation initialized via governance.
 - **Decision:** Adopting Living Folder Docs standard for this component.
 - **Consequences:** All future structural or contract changes must be recorded here.
-- **Rollback:** N/A (baseline adoption).
\ No newline at end of file
+- **Rollback:** N/A (baseline adoption).
+
+## 2026-11-28 ADR-002: Harden Shell Strict Mode (set -eu)
+
+- **Context:** Defensive Shell Protocol mandates strict mode. entrypoint.sh used `set -e` only; healthcheck.sh had no strict mode. POSIX sh lacks `pipefail` (ShellCheck SC3040), so bash pipefail was deferred to avoid interpreter risk.
+- **Decision:** Enable `set -eu` in both scripts. Audit all variable references to use `${VAR:-}` default syntax so `-u` (nounset) cannot abort on legitimately unset optional env vars. Defer `pipefail` until a bash migration is approved.
+- **Consequences:** Latent unset-variable bugs now fail fast instead of silently expanding to empty. No change to firewall/routing logic or nftables rules; idempotency preserved.
+- **Rollback:** Revert `set -eu` to prior state and remove default-syntax edits via git checkout (Manager-directed).
+- 2026-11-28 follow-up: restored `STARTUP_EPOCH_PATH` definition immediately after `set -eu` (hotfix) and tightened `TG_EXPOSE_HOST`/`WARP_CONNECT_TIMEOUT` numeric defaults in guards. Verified shellcheck clean.
+- 2026-11-28 QA second hotfix: HEALTHZ_CODE curl fallback (2>/dev/null || echo 000) for set -e safety.
\ No newline at end of file
diff --git a/bin/README.md b/bin/README.md
index 22fc0e0..ff2b027 100644
--- a/bin/README.md
+++ b/bin/README.md
@@ -11,6 +11,6 @@ Shell entrypoint and healthcheck for the TailZeroTrust container. `entrypoint.sh
 
 ## Key Risks & Invariants
 
-- Must run under `set -e` (entrypoint) / strict checks (healthcheck); firewall rules must be idempotent on re-runs.
+- Must run under `set -eu` (entrypoint and healthcheck); firewall rules must be idempotent on re-runs.
 - Healthcheck is the container's liveness gate; a failing probe restarts the container.
 - Do not break the WARP firewall exceptions (0x80000 mark) or tailnet routing.
\ No newline at end of file
diff --git a/bin/entrypoint.sh b/bin/entrypoint.sh
index 33b972b..4df17af 100644
--- a/bin/entrypoint.sh
+++ b/bin/entrypoint.sh
@@ -1,7 +1,7 @@
 #!/bin/sh
 # Sibling Docs: bin/README.md | Decisions: bin/DECISIONS.md
 
-set -e
+set -eu
 
 STARTUP_EPOCH_PATH="/tailzerotrust/.startup-epoch"
 
@@ -57,18 +57,18 @@ echo "** Start Cloudflare WARP    **"
 echo "******************************"
 
 mkdir -p "${WARP_DIR}"
-if [ -n "${WARP_ORGANIZATION}" ]; then
+if [ -n "${WARP_ORGANIZATION:-}" ]; then
   # Zero Trust enrollment happens on its own from the MDM file
-  echo "Enrolling to Zero Trust organization: ${WARP_ORGANIZATION}"
+  echo "Enrolling to Zero Trust organization: ${WARP_ORGANIZATION:-}"
   {
     echo "<dict>"
-    echo "  <key>organization</key><string>${WARP_ORGANIZATION}</string>"
-    if [ -n "${WARP_AUTH_CLIENT_ID}" ]; then
-      echo "  <key>auth_client_id</key><string>${WARP_AUTH_CLIENT_ID}</string>"
-      echo "  <key>auth_client_secret</key><string>${WARP_AUTH_CLIENT_SECRET}</string>"
+    echo "  <key>organization</key><string>${WARP_ORGANIZATION:-}</string>"
+    if [ -n "${WARP_AUTH_CLIENT_ID:-}" ]; then
+      echo "  <key>auth_client_id</key><string>${WARP_AUTH_CLIENT_ID:-}</string>"
+      echo "  <key>auth_client_secret</key><string>${WARP_AUTH_CLIENT_SECRET:-}</string>"
     fi
-    if [ -n "${WARP_PROTOCOL}" ]; then
-      echo "  <key>warp_tunnel_protocol</key><string>${WARP_PROTOCOL}</string>"
+    if [ -n "${WARP_PROTOCOL:-}" ]; then
+      echo "  <key>warp_tunnel_protocol</key><string>${WARP_PROTOCOL:-}</string>"
     fi
     echo "  <key>service_mode</key><string>warp</string>"
     echo "  <key>auto_connect</key><integer>1</integer>"
@@ -97,23 +97,23 @@ until warp status >/dev/null 2>&1; do
   i=$((i + 1))
 done
 
-if [ -n "${WARP_CONNECTOR_TOKEN}" ]; then
+if [ -n "${WARP_CONNECTOR_TOKEN:-}" ]; then
   echo "Registering as a WARP Connector"
-  warp registration show >/dev/null 2>&1 || warp connector new "${WARP_CONNECTOR_TOKEN}"
-elif [ -z "${WARP_ORGANIZATION}" ]; then
+  warp registration show >/dev/null 2>&1 || warp connector new "${WARP_CONNECTOR_TOKEN:-}"
+elif [ -z "${WARP_ORGANIZATION:-}" ]; then
   echo "Registering to consumer WARP"
   warp registration show >/dev/null 2>&1 || warp registration new
-  if [ -n "${WARP_LICENSE_KEY}" ]; then
-    warp registration license "${WARP_LICENSE_KEY}"
+  if [ -n "${WARP_LICENSE_KEY:-}" ]; then
+    warp registration license "${WARP_LICENSE_KEY:-}"
   fi
   warp mode warp
 fi
 warp connect >/dev/null 2>&1 || true
 
-echo "Waiting for WARP to connect (timeout ${WARP_CONNECT_TIMEOUT}s)"
+echo "Waiting for WARP to connect (timeout ${WARP_CONNECT_TIMEOUT:-120}s)"
 i=0
 until warp status 2>/dev/null | grep -qw Connected; do
-  if ! kill -0 "$WARP_PID" 2>/dev/null || [ "$i" -ge "${WARP_CONNECT_TIMEOUT}" ]; then
+  if ! kill -0 "$WARP_PID" 2>/dev/null || [ "$i" -ge "${WARP_CONNECT_TIMEOUT:-120}" ]; then
     echo "WARP failed to connect, exiting"
     warp status || true
     exit 1
@@ -126,8 +126,8 @@ warp status
 # Docker's embedded resolver answers from the host outside the tunnel, use the
 # fallback nameservers instead unless WARP has set up its own
 if grep -q '^nameserver 127\.0\.0\.11' /etc/resolv.conf; then
-  echo "Replacing Docker DNS resolver with: ${TG_NAMESERVERS}"
-  for nameserver in $(echo "${TG_NAMESERVERS}" | tr "," "\n"); do
+  echo "Replacing Docker DNS resolver with: ${TG_NAMESERVERS:-}"
+  for nameserver in $(echo "${TG_NAMESERVERS:-}" | tr "," "\n"); do
     if ipcalc -s -c "$nameserver"; then
       echo "nameserver $nameserver"
     else
@@ -187,7 +187,7 @@ iptables -P INPUT DROP
 iptables -N tg-input
 # Allow mihomo mixed proxy through the container firewall
 iptables -I tg-input 1 -p tcp --dport 7890 -j ACCEPT
-if [ "${TG_EXPOSE_HOST}" -eq 1 ]; then
+if [ "${TG_EXPOSE_HOST:-0}" -eq 1 ]; then
   iptables -A tg-input -i "${WARP_DEVICE}" -j ACCEPT
   iptables -A tg-input -i "${TS_DEVICE}" -j ACCEPT
 else
@@ -221,7 +221,7 @@ ip6tables -P INPUT DROP
 ip6tables -N tg-input
 # Allow mihomo mixed proxy through the container firewall
 ip6tables -I tg-input 1 -p tcp --dport 7890 -j ACCEPT
-if [ "${TG_EXPOSE_HOST}" -eq 1 ]; then
+if [ "${TG_EXPOSE_HOST:-0}" -eq 1 ]; then
   ip6tables -A tg-input -i "${WARP_DEVICE}" -j ACCEPT
   ip6tables -A tg-input -i "${TS_DEVICE}" -j ACCEPT
 else
@@ -299,7 +299,7 @@ export TS_USERSPACE="false"
 export TS_NETMON_IGNORE="${WARP_DEVICE}"
 export TS_TAILSCALED_EXTRA_ARGS="--tun=${TS_DEVICE} --port=${TS_PORT}"
 TS_EXTRA_ARGS="--reset --accept-routes --advertise-exit-node"
-if [ -n "${TS_LOGIN_SERVER}" ]; then TS_EXTRA_ARGS="$TS_EXTRA_ARGS --login-server=${TS_LOGIN_SERVER}"; fi
+if [ -n "${TS_LOGIN_SERVER:-}" ]; then TS_EXTRA_ARGS="$TS_EXTRA_ARGS --login-server=${TS_LOGIN_SERVER:-}"; fi
 export TS_EXTRA_ARGS
 
 # Record the startup epoch to file for reference
diff --git a/bin/healthcheck.sh b/bin/healthcheck.sh
index 07d0bbf..df7ab25 100644
--- a/bin/healthcheck.sh
+++ b/bin/healthcheck.sh
@@ -1,5 +1,6 @@
 #!/bin/sh
 # Sibling Docs: bin/README.md | Decisions: bin/DECISIONS.md
+set -eu
 
 # This is a path to execute scripts on a healthy Tailscale,
 # must be the same path as set in entrypoint.sh
@@ -29,7 +30,7 @@ update_warp_firewall() {
   nft "insert rule inet cloudflare-warp input ct state established,related accept comment \"tailzerotrust\""
 }
 
-if [ "$1" = "warp-firewall" ]; then
+if [ "${1:-}" = "warp-firewall" ]; then
   update_warp_firewall
   exit 0
 fi
@@ -69,7 +70,7 @@ if ! curl -fsS http://127.0.0.1:9090/ >/dev/null 2>&1; then
 fi
 
 # Check Tailscale health using the health check endpoint
-HEALTHZ_CODE="$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:9002/healthz")"
+HEALTHZ_CODE="$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:9002/healthz" 2>/dev/null || echo 000)"
 echo "Tailscale health endpoint returned response code: ${HEALTHZ_CODE}"
 if [ "$HEALTHZ_CODE" != "200" ]; then
   # The system is not healthy, delete epoch if present
diff --git a/tailscale-patches/README.md b/tailscale-patches/README.md
index ad5d88d..8d01c74 100644
--- a/tailscale-patches/README.md
+++ b/tailscale-patches/README.md
@@ -13,4 +13,5 @@ Patched Tailscale source patches inherited from TailGuard, applied during the ba
 ## Key Risks & Invariants
 
 - Patches must apply cleanly against the pinned Tailscale version in the base image (`ghcr.io/eurocruz/tailzerotrust`); version bumps may require rebase.
+- Shell strict-mode hardening does not touch patch files; patches remain unchanged.
 - Do not edit patch files by hand without regenerating via `git format-patch`.
\ No newline at end of file
```
<!-- END_GIT_DIFF -->
" path">
/home/mohammad/TailZeroTrust/tasks/backlog/03-deep-audit-update-cleanup.md