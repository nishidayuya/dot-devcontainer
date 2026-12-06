#!/bin/sh

set -eux

REF="${DOT_DEVCONTAINER_REF:-main}"
TARBALL_URL="https://github.com/nishidayuya/dot-devcontainer/archive/${REF}.tar.gz"

echo "Installing .devcontainer files from ${REF}..."

echo "Downloading and extracting..."
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/dot-devcontainer.XXXXXX")"
trap 'rm -rf "${tmp_dir}"' EXIT

# GitHub's tarball has a single top-level directory whose name depends on the
# ref (e.g. tag "v1.0.0" becomes "dot-devcontainer-1.0.0"), so strip it off
# instead of naming it. Picking the member with a wildcard is not portable:
# GNU tar needs --wildcards, which macOS's bsdtar rejects outright.
curl -fsSL --retry 3 --retry-all-errors "${TARBALL_URL}" | tar -xz --strip-components=1 -C "${tmp_dir}"

# .env.additional is not shipped at all and holds this project's environment,
# such as GH_TOKEN, so carry it over into the new tree. Copying rather than
# moving leaves the old tree intact until the swap below.
if [ -f .devcontainer/.env.additional ]; then
  cp -p .devcontainer/.env.additional "${tmp_dir}/.devcontainer/.env.additional"
fi
# settings.d ships empty and holds the settings this project chose, so carry it
# over the same way.
if [ -d .devcontainer/settings.d ]; then
  cp -Rp .devcontainer/settings.d/. "${tmp_dir}/.devcontainer/settings.d/"
fi
# Before settings.d, the allowed hosts and networks lived in allow_hosts.d and
# allow_networks.d, one script per file. Turn each of them into the same
# script in a settings.d directory of the same name, e.g. allow_hosts.d/
# 99-my-service into settings.d/99-my-service/allow_hosts, unless settings.d
# already has one.
for script_name in allow_hosts allow_networks; do
  for path in ".devcontainer/${script_name}.d"/*; do
    [ -f "${path}" ] || continue
    name="${path##*/}"
    setting_path="${tmp_dir}/.devcontainer/settings.d/${name}"
    [ -e "${setting_path}/${script_name}" ] && continue
    mkdir -p "${setting_path}"
    cp -p "${path}" "${setting_path}/${script_name}"
    echo "Moved ${path} to .devcontainer/settings.d/${name}/${script_name}."
  done
done

# Replace the existing .devcontainer directory only after the download
# succeeded, so a network failure does not leave the project without one.
rm -rf .devcontainer
mv "${tmp_dir}/.devcontainer" .devcontainer

echo "Done!"
