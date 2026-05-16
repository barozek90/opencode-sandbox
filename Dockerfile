FROM node:22-bookworm-slim

# ── proxy build-time (opcjonalne) ─────────────────────────────────────────────
ARG HTTP_PROXY
ARG HTTPS_PROXY
ARG NO_PROXY
ENV http_proxy=${HTTP_PROXY}
ENV https_proxy=${HTTPS_PROXY}
ENV no_proxy=${NO_PROXY}

RUN apt-get update && apt-get install -y --no-install-recommends \
        git curl ca-certificates openssh-client ripgrep \
        python3 make g++ \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g opencode-ai@v1.15.1

# ── wyczyść proxy z env finalnego obrazu ──────────────────────────────────────
ENV http_proxy=""
ENV https_proxy=""
ENV no_proxy=""

# ── user ──────────────────────────────────────────────────────────────────────
RUN groupadd -g 1001 agent && \
    useradd  -u 1001 -g agent -m -s /bin/bash agent && \
    mkdir -p /workspace /run/ssh && \
    chown agent:agent /workspace /run/ssh && \
    git config --system safe.directory /workspace

# ── konfiguracja opencode ─────────────────────────────────────────────────────
# config/ z hosta trafia do obrazu; entrypoint linkuje we właściwe miejsca
COPY --chown=agent:agent config/ /home/agent/.config-sandbox/

COPY --chown=agent:agent entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

USER agent
WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["opencode"]
