# Architectural Decisions: tailscale-patches

## 2026-11-26 ADR-001: Initial Slice Baseline

- **Context:** Baseline documentation initialized via governance.
- **Decision:** Adopting Living Folder Docs standard for this component.
- **Consequences:** All future structural or contract changes must be recorded here.
- **Rollback:** N/A (baseline adoption).

## 2026-12-06 ADR-002: Rebase target to Tailscale v1.106.4

- **Context:** The local Ubuntu 24.04 build compiles Tailscale from source instead of consuming a patched upstream base image. The patches were authored against v1.106.3 while the build targets the current stable v1.106.4.
- **Decision:** Keep all three patches unchanged and apply each with `git apply --check` followed by `git apply` during `docker build`. A failed hunk stops the build rather than silently dropping a fix.
- **Consequences:** Build verification on 2026-12-06 confirmed all three patches apply cleanly to v1.106.4 and the resulting `tailscaled`, `tailscale`, and `containerboot` binaries start successfully. Future Tailscale bumps must repeat the apply check.
- **Rollback:** Restore the v1.106.3 target in the Dockerfile and rebuild from the previous image definition.