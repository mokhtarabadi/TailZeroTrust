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