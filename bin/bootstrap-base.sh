#!/bin/bash
set -euo pipefail
# Sibling Docs: README.md | Decisions: DECISIONS.md
SRC_IMAGE=ghcr.io/eurocruz/tailzerotrust:latest
DST_IMAGE=tailzerotrust-base:local
EXPECTED_TS=v1.106.3
EXPECTED_WARP=2026.9.3927.0
docker pull "$SRC_IMAGE"
docker tag "$SRC_IMAGE" "$DST_IMAGE"
docker inspect "$DST_IMAGE" --format '{{.RepoTags}} {{.Id}}'
TS_VER="$(docker run --rm "$DST_IMAGE" tailscale version | head -n 1)"
echo "$TS_VER"
echo "$TS_VER" | grep -q "$EXPECTED_TS"
WARP_VER="$(docker run --rm "$DST_IMAGE" warp-cli --version 2>&1 || true)"
echo "$WARP_VER"
echo "$WARP_VER" | grep -q "$EXPECTED_WARP"
