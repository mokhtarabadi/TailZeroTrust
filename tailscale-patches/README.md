# Slice: tailscale-patches

## Duties

Patched Tailscale source patches inherited from TailGuard, applied during the local Docker build. They prevent Tailscale from taking over default routes and from adding conflicting firewall rules, so WARP retains egress control.

## Files

- `0001-net-netmon-Do-not-iterate-over-problematic-interface.patch`
- `0002-net-netmon-Allow-excluding-custom-interfaces.patch`
- `0003-wgengine-router-osrouter-Do-not-add-tailscale-rule.patch`

## Key Risks & Invariants

- Patches were authored against Tailscale v1.106.3. The local build now targets v1.106.4 and applies each patch with `git apply --check` before `git apply`; a failing hunk stops the build and requires a rebase. Apply status for v1.106.4 is recorded in DECISIONS.md.
- Shell strict-mode hardening does not touch patch files; patches remain unchanged.
- Do not edit patch files by hand without regenerating via `git format-patch`.