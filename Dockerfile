# Base provenance: local retag created via bin/bootstrap-base.sh from upstream latest
# Upstream source is ghcr.io/eurocruz/tailzerotrust latest and bootstrap asserts TS v1.106.3 and WARP 2026.9.3927.0.
# Clean hosts must run bin/bootstrap-base.sh once before docker compose build.
# Local build still derives from upstream and future refresh must record bootstrap version outputs.
# Compose uses local image tailzerotrust-mihomo:local with pull_policy build.
FROM tailzerotrust-base:local

# Install mihomo (latest release)
ARG MIHOMO_VERSION="v1.19.34"
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl && \
    curl -fsSL -o /tmp/mihomo.gz "https://github.com/MetaCubeX/mihomo/releases/download/${MIHOMO_VERSION}/mihomo-linux-amd64-${MIHOMO_VERSION}.gz" && \
    gunzip /tmp/mihomo.gz && \
    chmod +x /tmp/mihomo && \
    mv /tmp/mihomo /usr/local/bin/mihomo && \
    rm -rf /var/lib/apt/lists/*

# Copy mihomo config
COPY mihomo-config.yaml /tailzerotrust/mihomo-config.yaml

# Override entrypoint with our modified version.
COPY bin/entrypoint.sh /tailzerotrust/entrypoint.sh
RUN chmod 755 /tailzerotrust/entrypoint.sh

EXPOSE 7890

ENTRYPOINT ["/tailzerotrust/entrypoint.sh"]
