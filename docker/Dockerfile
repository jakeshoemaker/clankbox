# clankbox agent image — the fixed environment agents drop into.
#
# The one rule: NO agent CLI is baked into this image. Harnesses (claude,
# codex, whatever's next) get installed at runtime into a named volume
# (`clankbox-tools`, mounted at /home/agent/.local by bin/box), so they
# persist across containers without living in the image.

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash-completion \
    build-essential \
    ca-certificates \
    curl \
    fd-find \
    git \
    gnupg \
    jq \
    less \
    nano \
    openssh-client \
    python3 \
    python3-pip \
    python3-venv \
    ripgrep \
    sudo \
    unzip \
    vim \
    wget \
    zip \
 && rm -rf /var/lib/apt/lists/*

# Node LTS (most harnesses ship via npm)
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
 && apt-get install -y --no-install-recommends nodejs \
 && rm -rf /var/lib/apt/lists/*

# Replace the stock 24.04 'ubuntu' user with 'agent' at uid 1000 so files in
# the mounted worktree keep the host user's ownership. Passwordless sudo is
# fine here — the container is the sandbox; root inside it isn't root outside.
RUN userdel -r ubuntu \
 && useradd -m -u 1000 -s /bin/bash agent \
 && echo 'agent ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/agent \
 && chmod 440 /etc/sudoers.d/agent

USER agent
WORKDIR /work

# npm -g and pip --user both land in ~/.local → one volume persists every tool
ENV NPM_CONFIG_PREFIX=/home/agent/.local
ENV PATH=/home/agent/.local/bin:$PATH
RUN mkdir -p /home/agent/.local/bin

CMD ["sleep", "infinity"]
