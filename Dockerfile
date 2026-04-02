ARG BASE_IMAGE=debian:bookworm-slim
FROM ${BASE_IMAGE}

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG DEBIAN_FRONTEND=noninteractive
ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000
ARG WORKSPACE=/workspace

ARG NODE_VERSION=22.22.2
ARG BUN_VERSION=1.3.11
ARG UV_VERSION=0.11.3
ARG RUST_TOOLCHAIN_VERSION=1.94.1
ARG GO_VERSION=1.26.1
ARG STARSHIP_VERSION=1.24.2
ARG CLAUDE_CODE_VERSION=2.1.90
ARG CODEX_VERSION=0.118.0

ARG http_proxy
ARG https_proxy
ARG HTTP_PROXY
ARG HTTPS_PROXY
ARG no_proxy
ARG NO_PROXY

ENV LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    DEVCONTAINER=true \
    SHELL=/bin/zsh \
    EDITOR=vim \
    VISUAL=vim

USER root

RUN set -eux; \
    arch="$(dpkg --print-architecture)"; \
    if [[ "${arch}" != "amd64" ]]; then \
      echo "unsupported architecture: ${arch}" >&2; \
      exit 1; \
    fi; \
    export http_proxy="${http_proxy:-${HTTP_PROXY:-}}"; \
    export https_proxy="${https_proxy:-${HTTPS_PROXY:-}}"; \
    export no_proxy="${no_proxy:-${NO_PROXY:-}}"; \
    proxy_file=""; \
    timeout_file="/etc/apt/apt.conf.d/80network"; \
    use_tencent_mirror="false"; \
    mkdir -p /etc/apt/apt.conf.d; \
    if [[ -f /etc/os-release ]]; then \
      . /etc/os-release; \
      if [[ "${ID:-}" == "debian" && "${VERSION_CODENAME:-}" == "bookworm" ]]; then \
        use_tencent_mirror="true"; \
      fi; \
    fi; \
    { \
      echo 'Acquire::Retries "3";'; \
      echo 'Acquire::http::Timeout "30";'; \
      echo 'Acquire::https::Timeout "30";'; \
    } > "${timeout_file}"; \
    if [[ -n "${http_proxy}" || -n "${https_proxy}" ]]; then \
      proxy_file="/etc/apt/apt.conf.d/99proxy"; \
      : > "${proxy_file}"; \
      if [[ -n "${http_proxy}" ]]; then \
        echo "Acquire::http::Proxy \"${http_proxy}\";" >> "${proxy_file}"; \
      fi; \
      if [[ -n "${https_proxy}" ]]; then \
        echo "Acquire::https::Proxy \"${https_proxy}\";" >> "${proxy_file}"; \
      fi; \
    fi; \
    if [[ "${use_tencent_mirror}" == "true" ]]; then \
      apt-get update; \
      apt-get install -y --no-install-recommends ca-certificates; \
      rm -rf /var/lib/apt/lists/*; \
      rm -f /etc/apt/sources.list.d/debian.sources; \
      printf '%s\n' \
        'deb https://mirrors.cloud.tencent.com/debian/ bookworm main contrib non-free non-free-firmware' \
        'deb-src https://mirrors.cloud.tencent.com/debian/ bookworm main contrib non-free non-free-firmware' \
        '' \
        'deb https://mirrors.cloud.tencent.com/debian/ bookworm-updates main contrib non-free non-free-firmware' \
        'deb-src https://mirrors.cloud.tencent.com/debian/ bookworm-updates main contrib non-free non-free-firmware' \
        '' \
        'deb https://mirrors.cloud.tencent.com/debian/ bookworm-backports main contrib non-free non-free-firmware' \
        'deb-src https://mirrors.cloud.tencent.com/debian/ bookworm-backports main contrib non-free non-free-firmware' \
        '' \
        'deb https://mirrors.cloud.tencent.com/debian-security/ bookworm-security main contrib non-free non-free-firmware' \
        'deb-src https://mirrors.cloud.tencent.com/debian-security/ bookworm-security main contrib non-free non-free-firmware' \
        > /etc/apt/sources.list; \
    fi; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      bash \
      build-essential \
      ca-certificates \
      curl \
      dnsutils \
      fd-find \
      findutils \
      fzf \
      git \
      gh \
      gnupg \
      grep \
      iproute2 \
      ipset \
      iptables \
      jq \
      less \
      libssl-dev \
      man-db \
      nano \
      openssh-client \
      pkg-config \
      procps \
      python3 \
      python3-pip \
      python3-venv \
      ripgrep \
      rsync \
      sed \
      sudo \
      tar \
      unzip \
      vim \
      wget \
      xz-utils \
      zip \
      zsh; \
    rm -rf /var/lib/apt/lists/*; \
    rm -f "${proxy_file}"; \
    ln -sf /usr/bin/fdfind /usr/local/bin/fd

RUN set -eux; \
    effective_uid="${USER_UID}"; \
    effective_group="${USERNAME}"; \
    if ! getent group "${USER_GID}" >/dev/null; then \
      groupadd --gid "${USER_GID}" "${USERNAME}"; \
    else \
      effective_group="$(getent group "${USER_GID}" | cut -d: -f1)"; \
    fi; \
    if getent passwd "${USER_UID}" >/dev/null; then \
      effective_uid="$(awk -F: 'BEGIN { for (i = 1000; i < 65000; i++) used[i] = 0 } $3 >= 1000 && $3 < 65000 { used[$3] = 1 } END { for (i = 1000; i < 65000; i++) if (!used[i]) { print i; exit } }' /etc/passwd)"; \
    fi; \
    useradd --uid "${effective_uid}" --gid "${USER_GID}" --create-home --shell /bin/zsh "${USERNAME}"; \
    echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}"; \
    chmod 0440 "/etc/sudoers.d/${USERNAME}"; \
    mkdir -p "${WORKSPACE}" /home/${USERNAME}/.cargo /home/${USERNAME}/.config; \
    chown -R "${USERNAME}:${effective_group}" "${WORKSPACE}" /home/${USERNAME}

RUN set -eux; \
    export http_proxy="${http_proxy:-${HTTP_PROXY:-}}"; \
    export https_proxy="${https_proxy:-${HTTPS_PROXY:-}}"; \
    export no_proxy="${no_proxy:-${NO_PROXY:-}}"; \
    curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" -o /tmp/node.tar.xz; \
    tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 --no-same-owner; \
    rm -f /tmp/node.tar.xz; \
    curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz" -o /tmp/go.tar.gz; \
    rm -rf /usr/local/go; \
    tar -xzf /tmp/go.tar.gz -C /usr/local; \
    rm -f /tmp/go.tar.gz; \
    curl -fsSL "https://github.com/starship/starship/releases/download/v${STARSHIP_VERSION}/starship-x86_64-unknown-linux-gnu.tar.gz" -o /tmp/starship.tar.gz; \
    tar -xzf /tmp/starship.tar.gz -C /usr/local/bin starship; \
    rm -f /tmp/starship.tar.gz; \
    curl -fsSL "https://github.com/oven-sh/bun/releases/download/bun-v${BUN_VERSION}/bun-linux-x64.zip" -o /tmp/bun.zip; \
    unzip -q /tmp/bun.zip -d /opt; \
    ln -sf /opt/bun-linux-x64/bun /usr/local/bin/bun; \
    rm -f /tmp/bun.zip; \
    curl -fsSL "https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-x86_64-unknown-linux-gnu.tar.gz" -o /tmp/uv.tar.gz; \
    tar -xzf /tmp/uv.tar.gz -C /tmp; \
    install -m 0755 /tmp/uv-x86_64-unknown-linux-gnu/uv /usr/local/bin/uv; \
    install -m 0755 /tmp/uv-x86_64-unknown-linux-gnu/uvx /usr/local/bin/uvx; \
    rm -rf /tmp/uv.tar.gz /tmp/uv-x86_64-unknown-linux-gnu; \
    npm install -g \
      "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
      "@openai/codex@${CODEX_VERSION}" \
      "@openai/codex-linux-x64@npm:@openai/codex@${CODEX_VERSION}-linux-x64"; \
    npm cache clean --force

RUN set -eux; \
    export http_proxy="${http_proxy:-${HTTP_PROXY:-}}"; \
    export https_proxy="${https_proxy:-${HTTPS_PROXY:-}}"; \
    export no_proxy="${no_proxy:-${NO_PROXY:-}}"; \
    user_group="$(id -gn "${USERNAME}")"; \
    install -d -m 0755 -o "${USERNAME}" -g "${user_group}" /home/${USERNAME}/.cargo /home/${USERNAME}/.rustup; \
    su - "${USERNAME}" -s /bin/bash -c "export RUSTUP_DIST_SERVER='https://rsproxy.cn'; export RUSTUP_UPDATE_ROOT='https://rsproxy.cn/rustup'; export http_proxy='${http_proxy:-}'; export https_proxy='${https_proxy:-}'; export no_proxy='${no_proxy:-}'; curl --proto '=https' --tlsv1.2 -sSf https://rsproxy.cn/rustup-init.sh | sh -s -- -y --profile default --default-toolchain '${RUST_TOOLCHAIN_VERSION}'"; \
    install -d -m 0755 -o "${USERNAME}" -g "${user_group}" /home/${USERNAME}/.cargo; \
    printf '%s\n' \
      "[source.crates-io]" \
      "replace-with = 'rsproxy-sparse'" \
      "[source.rsproxy]" \
      "registry = \"https://rsproxy.cn/crates.io-index\"" \
      "[source.rsproxy-sparse]" \
      "registry = \"sparse+https://rsproxy.cn/index/\"" \
      "[registries.rsproxy]" \
      "index = \"https://rsproxy.cn/crates.io-index\"" \
      "[net]" \
      "git-fetch-with-cli = true" \
      > /home/${USERNAME}/.cargo/config.toml; \
    chown "${USERNAME}:${user_group}" /home/${USERNAME}/.cargo/config.toml

RUN set -eux; \
    user_group="$(id -gn "${USERNAME}")"; \
    printf '%s\n' \
      'export RUSTUP_DIST_SERVER="https://rsproxy.cn"' \
      'export RUSTUP_UPDATE_ROOT="https://rsproxy.cn/rustup"' \
      'export EDITOR="vim"' \
      'export VISUAL="vim"' \
      'if [ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]; then' \
      '  source /usr/share/doc/fzf/examples/key-bindings.zsh' \
      'fi' \
      'if [ -f /usr/share/doc/fzf/examples/completion.zsh ]; then' \
      '  source /usr/share/doc/fzf/examples/completion.zsh' \
      'fi' \
      'eval "$(starship init zsh)"' \
      > /home/${USERNAME}/.zshrc; \
    printf '%s\n' \
      'export RUSTUP_DIST_SERVER="https://rsproxy.cn"' \
      'export RUSTUP_UPDATE_ROOT="https://rsproxy.cn/rustup"' \
      'export EDITOR="vim"' \
      'export VISUAL="vim"' \
      'if [ -f /usr/share/doc/fzf/examples/key-bindings.bash ]; then' \
      '  source /usr/share/doc/fzf/examples/key-bindings.bash' \
      'fi' \
      'if [ -f /usr/share/doc/fzf/examples/completion.bash ]; then' \
      '  source /usr/share/doc/fzf/examples/completion.bash' \
      'fi' \
      'eval "$(starship init bash)"' \
      > /home/${USERNAME}/.bashrc; \
    chown "${USERNAME}:${user_group}" /home/${USERNAME}/.zshrc /home/${USERNAME}/.bashrc

COPY scripts/verify-tools.sh /usr/local/bin/verify-tools

RUN chmod +x /usr/local/bin/verify-tools

ENV HOME=/home/${USERNAME}
ENV PATH=/home/${USERNAME}/.cargo/bin:/home/${USERNAME}/.local/bin:/home/${USERNAME}/.bun/bin:/usr/local/go/bin:/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin

WORKDIR ${WORKSPACE}
USER ${USERNAME}

CMD ["/bin/zsh"]
