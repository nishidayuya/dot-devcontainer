# Only the run_at_docker_build scripts of settings.d are taken into the image
# build. COPY --from and RUN --mount from a stage are cached by content, so
# editing any other file in settings.d, such as an allow_hosts, leaves the cache
# of the run_at_docker_build step below intact.
FROM mcr.microsoft.com/devcontainers/base:debian-13 AS run-at-docker-build
COPY settings.d/ /settings.d/
RUN find /settings.d -mindepth 1 ! -type d ! -path '/settings.d/*/run_at_docker_build' -delete

FROM mcr.microsoft.com/devcontainers/base:debian-13

# Several RUN instructions below pipe a downloaded installer script or GPG key
# into another command. The default "/bin/sh -c" only reports the exit status of
# the last command of a pipeline, so a failed download would go unnoticed.
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Install git, gh, glab, Chromium, and other dependencies
RUN apt-get update && export DEBIAN_FRONTEND=noninteractive \
    && apt-get -y install --no-install-recommends \
    git \
    gh \
    glab \
    openssh-client \
    iptables \
    curl \
    ca-certificates \
    gpg \
    gnupg \
    build-essential \
    libssl-dev \
    libyaml-dev \
    libreadline6-dev \
    zlib1g-dev \
    libncurses5-dev \
    libffi-dev \
    libgdbm6 \
    libgdbm-dev \
    dbus \
    kmod \
    chromium \
    chromium-driver \
    wget \
    && rm -rf /var/lib/apt/lists/*

# Install mise
# The repository serves both amd64 and arm64, so the architecture is taken from
# dpkg instead of being named: hard-coding amd64 leaves "apt-get install mise"
# without a candidate on an arm64 host, such as an Apple Silicon Mac.
RUN arch="$(dpkg --print-architecture)" \
    && install -dm 755 /etc/apt/keyrings \
    && curl -fsSL --retry 3 --retry-all-errors https://mise.jdx.dev/gpg-key.pub | gpg --dearmor -o /etc/apt/keyrings/mise-archive-keyring.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/mise-archive-keyring.gpg arch=${arch}] https://mise.jdx.dev/deb stable main" | tee /etc/apt/sources.list.d/mise.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends mise \
    && rm -rf /var/lib/apt/lists/*

USER vscode
ENV MISE_DATA_DIR=/home/vscode/.local/share/mise
ENV MISE_CONFIG_DIR=/home/vscode/.config/mise
ENV PATH="/home/vscode/.local/bin:/home/vscode/.devcontainers/bin:/home/vscode/.local/share/mise/shims:${PATH}"

# DevPod reports anonymous usage statistics unless told not to. The firewall
# blocks that endpoint anyway, so turn it off rather than have every invocation
# wait on a rejected connection.
ENV DEVPOD_DISABLE_TELEMETRY=true

# Install tools
# Dev Container CLI is installed with the standalone script, which bundles its
# own Node.js runtime (https://github.com/devcontainers/cli#install-script)
RUN curl -fsSL --retry 3 --retry-all-errors https://raw.githubusercontent.com/devcontainers/cli/main/scripts/install.sh | sh
# DevPod CLI runs the same devcontainer.json on a pluggable backend. It ships as
# a single static binary (https://devpod.sh/docs/getting-started/install), and
# the built-in "docker" provider is registered here so that it targets the local
# Docker daemon provided by the docker-in-docker feature. That provider is
# embedded in the binary, so adding it needs no network access.
#
# Git credential and ssh signature forwarding are turned off because both work
# by rewriting ~/.gitconfig inside the workspace. Here that file is a symlink
# into /dev_container_home (see link-dev-container-home.sh), so
# DevPod would edit the shared configuration on the host and leave behind a
# credential helper and a gpg.ssh.program pointing at paths that only exist
# inside the workspace, breaking git outside of it.
#
# The default IDE is set to "none" because DevPod otherwise falls back to
# opening VS Code, and there is none to open in here. "devpod up" then just
# starts the workspace, and "devpod ssh" is how you enter it.
#
# The binary is downloaded straight to its final location: DevPod itself uses
# /tmp/devpod as a working directory, so staging the download there would make
# every later "mkdir /tmp/devpod" fail with "not a directory".
RUN arch="$(dpkg --print-architecture)" \
    && install -d -m 0755 /home/vscode/.local/bin \
    && curl -fsSL --retry 3 --retry-all-errors -o /home/vscode/.local/bin/devpod \
      "https://github.com/loft-sh/devpod/releases/latest/download/devpod-linux-${arch}" \
    && chmod 0755 /home/vscode/.local/bin/devpod \
    && devpod provider add docker \
    && devpod context set-options \
      -o SSH_INJECT_GIT_CREDENTIALS=false \
      -o GIT_SSH_SIGNATURE_FORWARDING=false \
    && devpod ide use none
# Install Claude Code via the native installer (https://code.claude.com/docs/ja/quickstart)
RUN curl -fsSL --retry 3 --retry-all-errors https://claude.ai/install.sh | bash
# Antigravity CLI is distributed as a native binary (installed to ~/.local/bin/agy), not via npm
RUN curl -fsSL --retry 3 --retry-all-errors https://antigravity.google/cli/install.sh | bash
RUN mise use -g ruby@latest
# Node.js, Rust and a Git built from source are not installed by default. Copy
# 14-nodejs, 80-rust or 70-git-scm from settings.d.example to settings.d to
# have the run_at_docker_build step at the end of this file install them.

# Setup shell for mise
# The single quotes are deliberate: mise has to be activated when the shell
# starts, not when the image is built.
# hadolint ignore=SC2016
RUN echo 'eval "$(mise activate bash)"' >> ~/.bashrc \
    && echo 'eval "$(mise activate zsh)"' >> ~/.zshrc

# Load settings.d/*/dot.bashrc and ~/.bashrc.local.d, and settings.d/*/dot.zshrc
# and ~/.zshrc.local.d
# These keep per-project and per-user shell settings out of the rc file itself,
# so that they can be added without editing anything the image ships.
# DOT_DEVCONTAINER_SETTINGS_PATH is set by devcontainer.json to the workspace's
# .devcontainer/settings.d, so an edit to a dot.bashrc takes effect in the next
# shell. ~/.bashrc.local.d and ~/.zshrc.local.d are symlinked in from
# /dev_container_home (see link-dev-container-home.sh), and come last so that a
# user's own settings can override the project's.
#
# The settings.d directories are filtered by the same name rule that
# run-settings.sh applies, so that a copy such as "00-github.orig" is skipped.
#
# The blocks are appended last, so that they run after the mise activation above
# and can therefore override it. The globs expand in collation order, which is
# how the files are sourced alphabetically, and they also expand to nothing
# useful when nothing matches: bash leaves the pattern as it is and the -f test
# rejects it, while zsh's (N) qualifier drops it. A missing directory is not an
# error either.
#
# The whole thing is one heredoc so that the two blocks read the way they end up
# in the rc files. It needs BuildKit, which every builder this image is built
# with uses: the classic "DOCKER_BUILDKIT=0" builder drops heredoc bodies.
RUN <<'DOCKERFILE_RUN'
cat >> ~/.bashrc <<'BASHRC'

# Source .devcontainer/settings.d/*/dot.bashrc and then every file in
# ~/.bashrc.local.d, each in alphabetical order.
if [ -n "${DOT_DEVCONTAINER_SETTINGS_PATH:-}" ]; then
  for __rc in "$DOT_DEVCONTAINER_SETTINGS_PATH"/*/dot.bashrc; do
    __name="${__rc%/*}"
    case "${__name##*/}" in
      *[!A-Za-z0-9_-]*) continue ;;
    esac
    [ -f "$__rc" ] && . "$__rc"
  done
fi
for __rc in ~/.bashrc.local.d/*; do
  [ -f "$__rc" ] && . "$__rc"
done
unset __rc __name
BASHRC

cat >> ~/.zshrc <<'ZSHRC'

# Source .devcontainer/settings.d/*/dot.zshrc and then every file in
# ~/.zshrc.local.d, each in alphabetical order.
if [ -n "${DOT_DEVCONTAINER_SETTINGS_PATH:-}" ]; then
  for __rc in "$DOT_DEVCONTAINER_SETTINGS_PATH"/*/dot.zshrc(N); do
    __name="${__rc%/*}"
    case "${__name##*/}" in
      *[!A-Za-z0-9_-]*) continue ;;
    esac
    [ -f "$__rc" ] && . "$__rc"
  done
fi
for __rc in ~/.zshrc.local.d/*(N); do
  [ -f "$__rc" ] && . "$__rc"
done
unset __rc __name
ZSHRC
DOCKERFILE_RUN

# Run settings.d/*/run_at_docker_build as the remote user, in directory name
# order. It comes last so that a change to those scripts rebuilds as little as
# possible. Both are mounted rather than copied, so nothing is left behind in
# the image, and run-settings.sh finds settings.d next to itself.
RUN --mount=type=bind,from=run-at-docker-build,source=/settings.d,target=/tmp/dot-devcontainer/settings.d \
    --mount=type=bind,source=run-settings.sh,target=/tmp/dot-devcontainer/run-settings.sh \
    /tmp/dot-devcontainer/run-settings.sh run_at_docker_build
