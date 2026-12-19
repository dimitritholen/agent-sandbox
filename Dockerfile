# Realistic, disposable dev machine for testing agent tooling on a clean install.
FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 TZ=Europe/Amsterdam

# --- System packages: toolchain, shells, editors, CLI utilities ---
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl wget gnupg locales tzdata sudo \
      build-essential pkg-config cmake make autoconf automake libtool \
      libssl-dev libffi-dev zlib1g-dev libsqlite3-dev libpq-dev \
      git git-lfs openssh-client rsync \
      zsh bash-completion tmux vim neovim nano less man-db \
      python3 python3-pip python3-venv python3-dev pipx \
      golang-go \
      jq yq ripgrep fd-find fzf bat tree htop unzip zip xz-utils \
      sqlite3 postgresql-client redis-tools shellcheck \
      iputils-ping dnsutils net-tools procps lsof file \
 && ln -s /usr/bin/fdfind /usr/local/bin/fd \
 && ln -s /usr/bin/batcat /usr/local/bin/bat \
 && locale-gen en_US.UTF-8 \
 && rm -rf /var/lib/apt/lists/*

# --- GitHub CLI (official apt repo) ---
RUN mkdir -p -m 755 /etc/apt/keyrings \
 && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
 && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
 && apt-get update && apt-get install -y gh \
 && rm -rf /var/lib/apt/lists/*

# --- Node.js (NodeSource) ---
ARG NODE_MAJOR=24
RUN curl -fsSL https://deb.nodesource.com/setup_${NODE_MAJOR}.x | bash - \
 && apt-get install -y nodejs \
 && corepack enable \
 && rm -rf /var/lib/apt/lists/*

# --- Non-root user with passwordless sudo, like a normal dev machine ---
RUN userdel -r ubuntu 2>/dev/null || true \
 && useradd -m -s /usr/bin/zsh -u 1000 dev \
 && echo "dev ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dev \
 && chmod 0440 /etc/sudoers.d/dev

USER dev
WORKDIR /home/dev
ENV HOME=/home/dev
ENV PATH=/home/dev/.local/bin:/home/dev/.npm-global/bin:/home/dev/.cargo/bin:$PATH

# --- User-level dev tooling: npm prefix, uv, rustup, oh-my-zsh ---
RUN mkdir -p ~/.npm-global ~/projects \
 && npm config set prefix ~/.npm-global \
 && curl -LsSf https://astral.sh/uv/install.sh | sh \
 && curl -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal \
 && sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended \
 && git lfs install

# --- Coding agents (official installers) ---
RUN curl -fsSL https://claude.ai/install.sh | bash
RUN curl -fsSL https://chatgpt.com/codex/install.sh | sh
RUN curl -fsSL https://pi.dev/install.sh | sh
RUN curl -fsSL https://antigravity.google/cli/install.sh | bash
RUN curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash

# PATH for interactive and login zsh/bash sessions
RUN printf '\nexport PATH="$HOME/.local/bin:$HOME/.npm-global/bin:$HOME/.cargo/bin:$PATH"\n' >> ~/.zshenv \
 && printf '\nexport PATH="$HOME/.local/bin:$HOME/.npm-global/bin:$HOME/.cargo/bin:$PATH"\n' >> ~/.bashrc

WORKDIR /home/dev/projects
CMD ["zsh", "-l"]
