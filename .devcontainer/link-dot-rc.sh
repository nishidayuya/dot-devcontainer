#!/bin/bash

set -eu

# Links settings.d/{number}-{name}/dot.bashrc to ~/.bashrc.d/{number}-{name},
# and dot.zshrc to ~/.zshrc.d/{number}-{name} the same way. The Dockerfile has
# ~/.bashrc and ~/.zshrc source those directories, just before
# ~/.bashrc.local.d and ~/.zshrc.local.d.
#
# The links point into the workspace, so an edit to a dot.bashrc takes effect in
# the next shell without restarting the container.

settings_path="$(cd "$(dirname "$0")" && pwd)/settings.d"

# Expand to nothing when no setting has the file.
shopt -s nullglob

for shell in bash zsh; do
  rc_d_path="${HOME}/.${shell}rc.d"

  # link-dev-container-home.sh replaces it with a symlink when
  # /dev_container_home has an entry of that name. Linking into it would then
  # write into the directory shared with the host, so leave it alone.
  if [ -L "${rc_d_path}" ]; then
    echo "${rc_d_path} is a symlink. Skipping." >&2
    continue
  fi

  mkdir -p "${rc_d_path}"

  # Drop the links of the previous start, so that a setting removed from
  # settings.d is no longer sourced. Only symlinks are removed, so nothing but
  # a link is lost.
  find "${rc_d_path}" -mindepth 1 -maxdepth 1 -type l -delete

  for path in "${settings_path}"/*/"dot.${shell}rc"; do
    name="$(basename "$(dirname "${path}")")"

    # The same rule run-settings.sh applies to the directory names.
    case "${name}" in
      *[!A-Za-z0-9_-]*)
        continue
        ;;
    esac

    ln -sfn "${path}" "${rc_d_path}/${name}"
    echo "Linked ${rc_d_path}/${name} -> ${path}."
  done
done
