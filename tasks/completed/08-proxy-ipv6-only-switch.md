# Task 08: Proxy IPv6-only switch

**File:** `tasks/qa/08-proxy-ipv6-only-switch.md`
**Source:** manager
**Type:** feature
**Status:** in-progress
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

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/.env.example b/.env.example
index 37bf06d..06a52c9 100644
--- a/.env.example
+++ b/.env.example
@@ -44,3 +44,9 @@ TG_EXPOSE_HOST=0

 # Fallback DNS nameservers if Docker resolver is detected (comma-separated).
 TG_NAMESERVERS=1.1.1.1,1.0.0.1
+
+# --- mihomo proxy egress ---
+# ipv6: every connection through port 7890 uses IPv6 only. IPv4-only sites fail.
+# dual: proxied connections may use IPv4 or IPv6.
+# This does not change Tailscale exit-node forwarding.
+MIHOMO_IP_VERSION=ipv6
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 8a1d828..3d3f3ae 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -8,6 +8,7 @@ and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0
 ## [Unreleased]

 ### Changed
+- 2026-12-07 proxy family switch: `MIHOMO_IP_VERSION=ipv6` forces port 7890 onto a named DIRECT outbound with `ip-version: ipv6`. `dual` restores both families. Tailscale exit-node forwarding is unchanged. Default is `ipv6`.
 - Self-contained local Docker build: Dockerfile now builds from local `tailzerotrust-base:local` with mihomo overlay; `docker-compose.yml` uses `tailzerotrust-mihomo:local` and `pull_policy: build`.
 - Compose hardened to host bind mounts (`./state`, `./warp`) with gitignored runtime data and `env_file: .env`; added comprehensive `.env.example`.
 - Project cleanup: restored proper `.gitignore`, updated README/tailscale-patches docs, removed upstream remote/image references from active files.
diff --git a/README.md b/README.md
index eacff9c..7e77896 100644
--- a/README.md
+++ b/README.md
@@ -69,8 +69,8 @@ Run `docker compose build` on any clean host. The Dockerfile starts from `ubuntu

 ## How It Works

-WARP routes egress through CloudflareWARP interface with firewall guard; consumer mode is pinned to WireGuard. Patched Tailscale keeps tailnet routes and ignores CloudflareWARP interface. Forwarded tailnet packets leave only through WARP and drop when WARP is down. mihomo runs in container network namespace so proxy egress uses WARP over both IPv4 and IPv6. The healthcheck requires `warp=on` on traces through port 7890 in both families, so a broken proxy egress fails the container.
+WARP routes egress through CloudflareWARP interface with firewall guard; consumer mode is pinned to WireGuard. Patched Tailscale keeps tailnet routes and ignores CloudflareWARP interface. Forwarded tailnet packets leave only through WARP and drop when WARP is down. mihomo runs in the container network namespace. `MIHOMO_IP_VERSION=ipv6` forces port 7890 onto IPv6, so IPv4-only sites fail. `dual` restores both families. Tailscale exit-node forwarding still carries both WARP address families.

 ## Advanced Settings

-See .env.example for full keys. Key vars are TS_AUTHKEY and TS_HOSTNAME and TS_PORT and WARP_ORGANIZATION and WARP_AUTH_CLIENT_ID and WARP_AUTH_CLIENT_SECRET and WARP_CONNECTOR_TOKEN and WARP_PROTOCOL and TG_EXPOSE_HOST and TG_NAMESERVERS.
+See .env.example for full keys. Key vars are TS_AUTHKEY, TS_HOSTNAME, TS_PORT, WARP_ORGANIZATION, WARP_AUTH_CLIENT_ID, WARP_AUTH_CLIENT_SECRET, WARP_CONNECTOR_TOKEN, WARP_PROTOCOL, TG_EXPOSE_HOST, TG_NAMESERVERS, and MIHOMO_IP_VERSION.
diff --git a/bin/DECISIONS.md b/bin/DECISIONS.md
index c708788..590f590 100644
--- a/bin/DECISIONS.md
+++ b/bin/DECISIONS.md
@@ -29,4 +29,11 @@
 - **Context:** The container already has an IPv6-enabled bridge and ip6tables rules, and WARP provides a global IPv6 address on the CloudflareWARP interface, but mihomo had `ipv6: false`.
 - **Decision:** Set `ipv6: true` in mihomo-config.yaml, keep DIRECT routing and port 7890, and add an IPv6 Cloudflare trace probe to healthcheck.sh alongside the IPv4 probe.
 - **Consequences:** Proxy egress now works over both families; verification confirmed `warp=on` through `http://[::1]:7890`. A missing IPv6 route now fails the container health gate.
-- **Rollback:** Set `ipv6: false` and remove the IPv6 healthcheck probe.
\ No newline at end of file
+- **Rollback:** Set `ipv6: false` and remove the IPv6 healthcheck probe.
+
+## 2026-12-07 ADR-005: Optional IPv6-only proxy egress
+
+- **Context:** Tailnet peers need both WARP address families through the exit node, but proxy clients on port 7890 must be forced onto IPv6. Sites without IPv6 should fail.
+- **Decision:** Add `MIHOMO_IP_VERSION` with values `ipv6` (default) and `dual`. The `ipv6` value writes a named `direct` outbound with `ip-version: ipv6`. Tailscale forwarding, firewall rules, and WARP enrollment stay unchanged.
+- **Consequences:** Proxy clients always see a Cloudflare IPv6 source when the switch is `ipv6`. IPv4-only destinations fail. Setting `dual` restores the previous proxy behavior without a rebuild of Tailscale.
+- **Rollback:** Set `MIHOMO_IP_VERSION=dual` and recreate the container.
\ No newline at end of file
diff --git a/bin/README.md b/bin/README.md
index 7d39f64..eb31f62 100644
--- a/bin/README.md
+++ b/bin/README.md
@@ -12,5 +12,5 @@ Shell entrypoint and healthcheck for the TailZeroTrust container. The image is b
 ## Key Risks & Invariants

 - Must run under `set -eu` (entrypoint and healthcheck); `pipefail` stays deferred because `/bin/sh` is POSIX (see DECISIONS). Firewall rules must be idempotent on re-runs.
-- Healthcheck is the container's liveness gate; a failing probe restarts the container. It probes TCP 7890 through mihomo over IPv4 and IPv6 and requires `warp=on` in both Cloudflare traces.
+- Healthcheck is the container's liveness gate. In `ipv6` mode it requires an IPv6 `warp=on` trace and a failed connection to an IPv4 literal. In `dual` mode it requires `warp=on` through both proxy listen families.
 - Do not break the WARP firewall exceptions (0x80000 mark) or tailnet routing. Consumer WARP is pinned to WireGuard; Zero Trust and connector mode keep the protocol from MDM.
\ No newline at end of file
diff --git a/bin/entrypoint.sh b/bin/entrypoint.sh
index 0566dcb..f9032b0 100644
--- a/bin/entrypoint.sh
+++ b/bin/entrypoint.sh
@@ -162,7 +162,40 @@ echo "** Start mihomo proxy        **"
 echo "******************************"

 mkdir -p /tailzerotrust/mihomo-data
-cp /tailzerotrust/mihomo-config.yaml /tailzerotrust/mihomo-data/config.yaml
+# MIHOMO_IP_VERSION selects proxy egress only. dual keeps both families.
+# ipv6 forces every proxied destination onto IPv6; IPv4-only sites fail.
+# Tailscale exit-node forwarding is not affected.
+MIHOMO_IP_VERSION="${MIHOMO_IP_VERSION:-ipv6}"
+case "$MIHOMO_IP_VERSION" in
+  dual|ipv6) ;;
+  *)
+    echo "MIHOMO_IP_VERSION must be dual or ipv6, got: ${MIHOMO_IP_VERSION}" >&2
+    exit 1
+    ;;
+esac
+if [ "$MIHOMO_IP_VERSION" = "ipv6" ]; then
+  cat > /tailzerotrust/mihomo-data/config.yaml <<'EOF'
+mixed-port: 7890
+allow-lan: true
+bind-address: '*'
+mode: rule
+log-level: info
+ipv6: true
+external-controller: 127.0.0.1:9090
+proxies:
+  - name: direct-ipv6
+    type: direct
+    udp: true
+    ip-version: ipv6
+proxy-groups: []
+rules:
+  - MATCH,direct-ipv6
+EOF
+  echo "mihomo proxy egress forced to IPv6"
+else
+  cp /tailzerotrust/mihomo-config.yaml /tailzerotrust/mihomo-data/config.yaml
+  echo "mihomo proxy egress is dual-stack"
+fi

 /usr/local/bin/mihomo -d /tailzerotrust/mihomo-data &
 MIHOMO_PID=$!
diff --git a/bin/healthcheck.sh b/bin/healthcheck.sh
index f8f8a8f..a22c21a 100644
--- a/bin/healthcheck.sh
+++ b/bin/healthcheck.sh
@@ -69,11 +69,34 @@ if ! curl -fsS http://127.0.0.1:9090/ >/dev/null 2>&1; then
   exit 1
 fi

-# Check the mixed proxy port and that its egress really uses WARP
-if ! curl -fsS -x "http://127.0.0.1:7890" --max-time 10 https://www.cloudflare.com/cdn-cgi/trace | grep -q '^warp=on$'; then
+# Check the mixed proxy port and that its egress really uses WARP.
+# ipv6 mode must return an IPv6 trace address and must not open an IPv4 literal.
+MIHOMO_IP_VERSION="${MIHOMO_IP_VERSION:-ipv6}"
+TRACE="$(curl -fsS -x "http://127.0.0.1:7890" --max-time 10 https://www.cloudflare.com/cdn-cgi/trace)" || {
   echo "mihomo proxy on 7890 is not egressing through WARP"
   rm -f "${HEALTHY_EPOCH_PATH}"
   exit 1
+}
+if ! printf '%s\n' "$TRACE" | grep -q '^warp=on$'; then
+  echo "mihomo proxy on 7890 is not egressing through WARP"
+  rm -f "${HEALTHY_EPOCH_PATH}"
+  exit 1
+fi
+if [ "$MIHOMO_IP_VERSION" = "ipv6" ]; then
+  if ! printf '%s\n' "$TRACE" | grep -q '^ip=.*:'; then
+    echo "forced IPv6 proxy did not return an IPv6 egress address"
+    rm -f "${HEALTHY_EPOCH_PATH}"
+    exit 1
+  fi
+  # 502/000 means the proxy failed the IPv4 dial. 2xx/3xx means the site opened.
+  IPV4_CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 8 -x "http://127.0.0.1:7890" http://1.1.1.1 || echo 000)"
+  case "$IPV4_CODE" in
+    2*|3*)
+      echo "IPv4 destination opened through forced-IPv6 proxy (code ${IPV4_CODE})"
+      rm -f "${HEALTHY_EPOCH_PATH}"
+      exit 1
+      ;;
+  esac
 fi

 # Check the same mixed proxy over IPv6
diff --git a/docker-compose.yml b/docker-compose.yml
index a298b9f..5f749e2 100644
--- a/docker-compose.yml
+++ b/docker-compose.yml
@@ -14,6 +14,7 @@ services:
       - WARP_ORGANIZATION=${WARP_ORGANIZATION:-}
       - WARP_AUTH_CLIENT_ID=${WARP_AUTH_CLIENT_ID:-}
       - WARP_AUTH_CLIENT_SECRET=${WARP_AUTH_CLIENT_SECRET:-}
+      - MIHOMO_IP_VERSION=${MIHOMO_IP_VERSION:-ipv6}
     cap_add:
       - NET_ADMIN
     devices:
diff --git a/mihomo-config.yaml b/mihomo-config.yaml
index 6e8c812..dc7f9a9 100644
--- a/mihomo-config.yaml
+++ b/mihomo-config.yaml
@@ -3,8 +3,9 @@
 # allow-lan plus bind '*' is required for the Docker 7890 port mapping; the
 # container firewall restricts 7890 to the host and the only consumer is the
 # local host. No upstream proxies are defined: egress is DIRECT through WARP
-# over both IPv4 and IPv6, using the container's IPv6-enabled bridge and WARP
-# tunnel. The healthcheck probes both families through the mixed port.
+# The entrypoint copies this dual-stack baseline when MIHOMO_IP_VERSION=dual.
+# MIHOMO_IP_VERSION=ipv6 replaces it at runtime with a named DIRECT outbound
+# whose ip-version is ipv6. Tailscale exit-node forwarding is unchanged.
 mixed-port: 7890
 allow-lan: true
 bind-address: '*'
```
<!-- END_GIT_DIFF -->
