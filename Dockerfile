# syntax=docker/dockerfile:1

FROM node:26-trixie-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e

ENV DEBIAN_FRONTEND=noninteractive

# Base system packages and GitHub CLI (official apt repo, multi-arch).
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        curl \
        fd-find \
        file \
        fonts-ipafont-gothic \
        git \
        jq \
        less \
        openssh-client \
        patch \
        poppler-utils \
        procps \
        python-is-python3 \
        python3 \
        python3-venv \
        ripgrep \
        sqlite3 \
        tree \
        unzip \
        wget \
        zip \
        zstd \
    && ln -sf /usr/bin/fdfind /usr/local/bin/fd \
    && install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && printf 'deb [arch=%s signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\n' \
        "$(dpkg --print-architecture)" \
        > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

# uv (pinned multi-arch official image, tracked by Dependabot).
COPY --from=ghcr.io/astral-sh/uv:0.10.0@sha256:78a7ff97cd27b7124a5f3c2aefe146170793c56a1e03321dd31a289f6d82a04f /uv /uvx /usr/local/bin/

# Global TypeScript compiler (`tsc`).
RUN npm install -g typescript && npm cache clean --force

# Dedicated Python virtual environment on PATH (avoids PEP 668 externally managed errors).
RUN python3 -m venv /opt/venv
ENV VIRTUAL_ENV=/opt/venv
ENV NPM_CONFIG_PREFIX=/home/agent/.npm-global
ENV AGENT_ENV_DOC=/etc/agent-env.md
ENV PATH="/home/agent/.local/bin:/home/agent/.opencode/bin:/home/agent/.npm-global/bin:/opt/venv/bin:${PATH}"

# General-purpose Python utilities for document, PDF, data, and browser automation.
RUN pip install --no-cache-dir \
        beautifulsoup4 \
        charset-normalizer \
        lxml \
        matplotlib \
        openpyxl \
        pandas \
        pdfplumber \
        pillow \
        playwright \
        pypdf \
        python-docx \
        python-pptx \
        pyyaml \
        reportlab \
    && pip check

# Playwright Chromium installed outside $HOME so any non-root user can launch it.
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright
RUN python -m playwright install --with-deps chromium \
    && chmod -R a+rX /opt/ms-playwright \
    && rm -rf /var/lib/apt/lists/*

# Non-root `agent` user (reusing UID/GID 1000 from the base `node` user cleanly, no sudo).
# Preserve PATH and env vars for login shells (`bash -lc`) via `/etc/profile.d/`.
RUN git config --system --add safe.directory '*' \
    && cat <<'EOF' > /etc/profile.d/agent-venv.sh
export VIRTUAL_ENV=/opt/venv
export PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright
export NPM_CONFIG_PREFIX="${HOME:-/home/agent}/.npm-global"
export AGENT_ENV_DOC=/etc/agent-env.md
export PATH="${HOME:-/home/agent}/.local/bin:${HOME:-/home/agent}/.opencode/bin:${HOME:-/home/agent}/.npm-global/bin:/opt/venv/bin:${PATH}"
EOF
RUN chmod 0644 /etc/profile.d/agent-venv.sh \
    && groupmod -n agent node \
    && usermod -l agent -d /home/agent -m -s /bin/bash node \
    && mkdir -p /home/agent/.local/bin /home/agent/.npm-global/bin /home/agent/.opencode/bin /workspace /mnt \
    && chown -R agent:agent /home/agent /workspace /mnt

# In-container environment reference for AI agents (read-only for agent user).
COPY --chown=root:root --chmod=0644 agent-env.md /etc/agent-env.md

# Startup entrypoint (first-run official CLI installer).
COPY --chown=root:root --chmod=0755 entrypoint.sh /usr/local/bin/agent-entrypoint.sh

USER agent
WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/agent-entrypoint.sh"]
CMD ["bash"]
