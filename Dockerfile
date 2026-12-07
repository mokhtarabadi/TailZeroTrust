# Local build from Ubuntu 24.04. All runtime components are installed during
# docker build from official sources. No upstream image or host bootstrap is used.
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive TZ=UTC

# Keep this ARG line format: .github/workflows/update.yml parses it with sed.
ARG MIHOMO_VERSION="v1.19.34"
ARG TAILSCALE_VERSION="v1.106.4"
ARG USQUE_REF="6aa03fc97d12848dce34eedbd187fb1077b5d1ea"

# Base packages plus the Cloudflare WARP client from its official apt repository.
RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg dbus iproute2 iptables nftables ipcalc ethtool procps jq gzip; \
    curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg \
      | gpg --dearmor -o /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg; \
    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ noble main" \
      > /etc/apt/sources.list.d/cloudflare-client.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends cloudflare-warp=2026.9.3927.0; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

# Tailscale is built from source so the three container fixes in
# tailscale-patches/ stay applied. containerboot is the image bootstrap used
# by bin/entrypoint.sh and is built from the same source tree.
COPY tailscale-patches/ /patches/
RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends git ca-certificates curl; \
    curl -fsSL -o /tmp/ts-go.mod "https://raw.githubusercontent.com/tailscale/tailscale/${TAILSCALE_VERSION}/go.mod"; \
    GO_VERSION="$(awk '$1 == "go" {print $2}' /tmp/ts-go.mod)"; \
    echo "Building Tailscale ${TAILSCALE_VERSION} with Go ${GO_VERSION}"; \
    curl -fsSL -o /tmp/go.tgz "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz"; \
    echo "7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840  /tmp/go.tgz" | sha256sum -c -; \
    tar -C /usr/local -xzf /tmp/go.tgz; \
    export PATH="/usr/local/go/bin:${PATH}"; \
    export GOTOOLCHAIN=auto; \
    git clone --depth 1 --branch "${TAILSCALE_VERSION}" https://github.com/tailscale/tailscale.git /tmp/tailscale; \
    cd /tmp/tailscale; \
    git apply --check /patches/0001-net-netmon-Do-not-iterate-over-problematic-interface.patch; \
    git apply /patches/0001-net-netmon-Do-not-iterate-over-problematic-interface.patch; \
    git apply --check /patches/0002-net-netmon-Allow-excluding-custom-interfaces.patch; \
    git apply /patches/0002-net-netmon-Allow-excluding-custom-interfaces.patch; \
    git apply --check /patches/0003-wgengine-router-osrouter-Do-not-add-tailscale-rule.patch; \
    git apply /patches/0003-wgengine-router-osrouter-Do-not-add-tailscale-rule.patch; \
    go build -o /usr/local/bin/tailscaled ./cmd/tailscaled; \
    go build -o /usr/local/bin/tailscale ./cmd/tailscale; \
    go build -o /usr/local/bin/containerboot ./cmd/containerboot; \
    tailscaled --version; \
    tailscale version; \
    curl -fsSL -o /tmp/usque.tar.gz "https://github.com/Diniboy1123/usque/archive/${USQUE_REF}.tar.gz"; \
    echo "ac5224f39a8d23a50d7318955ff8ef24b54d4cb49316c0df17cb3d265685d2e2  /tmp/usque.tar.gz" | sha256sum -c -; \
    mkdir -p /tmp/usque; \
    tar -C /tmp/usque --strip-components=1 -xzf /tmp/usque.tar.gz; \
    cd /tmp/usque; \
    go build -o /usr/local/bin/usque .; \
    usque version; \
    cd /; \
    rm -rf /tmp/tailscale /tmp/usque /tmp/usque.tar.gz /tmp/go.tgz /tmp/ts-go.mod; \
    rm -rf /usr/local/go; \
    apt-get purge -y git; \
    apt-get autoremove -y; \
    rm -rf /var/lib/apt/lists/*

# mihomo is pinned and verified against the digest GitHub publishes for the asset.
RUN set -eu; \
    curl -fsSL -o /tmp/mihomo.gz "https://github.com/MetaCubeX/mihomo/releases/download/${MIHOMO_VERSION}/mihomo-linux-amd64-${MIHOMO_VERSION}.gz"; \
    DIGEST=""; \
    for i in 1 2 3; do \
      DIGEST="$(curl -fsSL "https://api.github.com/repos/MetaCubeX/mihomo/releases/tags/${MIHOMO_VERSION}" \
        | jq -r --arg name "mihomo-linux-amd64-${MIHOMO_VERSION}.gz" '.assets[] | select(.name == $name) | .digest' \
        | sed 's/^sha256://')" || DIGEST=""; \
      [ -n "$DIGEST" ] && break; \
      sleep 2; \
    done; \
    if [ -z "$DIGEST" ] && [ "${MIHOMO_VERSION}" = "v1.19.34" ]; then \
      echo "WARNING: GitHub API unavailable, using pinned digest for ${MIHOMO_VERSION}"; \
      DIGEST="223fab877e5795ce780ba39902e5f0b1113c1256ae244a7160f1165e017e9ccc"; \
    fi; \
    [ -n "$DIGEST" ]; \
    echo "$DIGEST  /tmp/mihomo.gz" | sha256sum -c -; \
    gunzip /tmp/mihomo.gz; \
    install -m 0755 /tmp/mihomo /usr/local/bin/mihomo; \
    mihomo -v; \
    rm -f /tmp/mihomo

COPY mihomo-config.yaml /tailzerotrust/mihomo-config.yaml
COPY bin/entrypoint.sh /tailzerotrust/entrypoint.sh
COPY bin/healthcheck.sh /tailzerotrust/healthcheck.sh
RUN chmod 755 /tailzerotrust/entrypoint.sh /tailzerotrust/healthcheck.sh

EXPOSE 7890
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 CMD /tailzerotrust/healthcheck.sh
ENTRYPOINT ["/tailzerotrust/entrypoint.sh"]
