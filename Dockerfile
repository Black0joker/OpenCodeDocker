# syntax=docker/dockerfile:1

# Node 24 LTS + Debian Bookworm Slim: gives us a modern Node.js/npm plus a
# small, glibc-based Linux that the OpenCode native binary supports.
FROM node:24-bookworm-slim

# Optional: pin the OpenCode version, e.g. --build-arg OPENCODE_VERSION=2.0.0
ARG OPENCODE_VERSION=""

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    TERM=xterm-256color \
    SHELL=/bin/bash \
    HOME=/root

# ---------------------------------------------------------------------------
# Important packages (dev tools, compilers, Python, search and network tools)
# ---------------------------------------------------------------------------
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        wget \
        git \
        openssh-client \
        gnupg \
        jq \
        unzip \
        zip \
        xz-utils \
        tar \
        less \
        nano \
        vim-tiny \
        procps \
        sudo \
        build-essential \
        pkg-config \
        python3 \
        python3-pip \
        python3-venv \
        ripgrep \
        fd-find \
        fzf \
    && rm -rf /var/lib/apt/lists/* \
    && ln -sf "$(command -v fdfind)" /usr/local/bin/fd

# ---------------------------------------------------------------------------
# OpenCode (official install script, V2)
# https://opencode.ai/docs/
# ---------------------------------------------------------------------------
RUN set -eux; \
    if [ -n "${OPENCODE_VERSION}" ]; then \
        curl -fsSL https://opencode.ai/v2/install | bash -s -- --no-modify-path --version "${OPENCODE_VERSION}"; \
    else \
        curl -fsSL https://opencode.ai/v2/install | bash -s -- --no-modify-path; \
    fi; \
    ln -sf /root/.opencode/bin/opencode /usr/local/bin/opencode; \
    opencode --version

# ---------------------------------------------------------------------------
# Runtime
# ---------------------------------------------------------------------------
WORKDIR /workspace

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh \
    && sed -i 's/\r$//' /usr/local/bin/docker-entrypoint.sh

# OpenCode server port on Linux. Publish it to the host with `-p` / `ports:`.
EXPOSE 49374

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
