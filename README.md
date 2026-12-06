# dot-devcontainer

[![License X11](https://img.shields.io/badge/license-X11-blue.svg)](https://raw.githubusercontent.com/nishidayuya/dot-devcontainer/main/LICENSE.txt)
[![Latest tag](https://img.shields.io/github/v/tag/nishidayuya/dot-devcontainer)](https://github.com/nishidayuya/dot-devcontainer/tags)

A Dev Container configuration template pre-installed with `mise`, featuring network access control (allowlist approach) via firewall.

## Features

- **Tool Management:** Manage Node.js, Ruby, and other tools using `mise`.
- **AI Integration:** `Claude Code` (`claude`), `Codex CLI` (`codex`) and `Antigravity CLI` (`agy`) can be installed through `settings.d.example/63-anthropic`, `65-codex` and `67-antigravity`.
- **Nested dev containers:** The `Dev Container CLI` (`devcontainer`) and the `DevPod CLI` (`devpod`) can be installed through `settings.d.example/75-devcontainer-cli` and `77-devpod`, so a project's dev container can be built and started from inside this one.
- **Security:** Outbound network traffic is restricted using `iptables` to only allow connections to specified hosts.
- **Self-contained settings:** Each directory in `.devcontainer/settings.d/` is one setting that can allow hosts and networks through the firewall, install tools at image build time, and run commands on the host or on start. Copying one directory from `.devcontainer/settings.d.example/` is all it takes to enable a service such as GitHub or Rust.
- **Local network access:** The private ranges of RFC 1918 are reachable on every port, so a service running on the host or on another machine on the LAN can be used from inside the container. The host itself is reachable as `host.docker.internal`, on Linux as well as on Docker Desktop.
- **Shell drop-in directories:** `~/.bashrc` and `~/.zshrc` source the `dot.bashrc` and `dot.zshrc` files of `.devcontainer/settings.d/`, and then every file in `~/.bashrc.local.d/` and `~/.zshrc.local.d/`, in alphabetical order.
- **GPU access:** An NVIDIA GPU on the host can be passed to the container through `.devcontainer/.env.additional`, and a host without a GPU starts the container as before.
- **Independent home directory:** The directory pointed to by `DOT_DEVCONTAINER_HOME` on the host is mounted at `/dev_container_home`, and its entries are symlinked into the container home directory on start. Your real home directory is never mounted.

## Stack

- **OS:** Debian 13 (Bookworm)
- **Package Managers:** `apt` (`gem`, `npm` and `cargo` are available once Ruby, Node.js and Rust are installed through `43-ruby`, `45-nodejs` and `47-rust`)
- **Key Tools:**
  - `mise`
  - `gh` (GitHub CLI)
  - `glab` (GitLab CLI)
  - `docker-in-docker`
  - `devcontainer` (Dev Container CLI, through `75-devcontainer-cli`)
  - `devpod` (DevPod CLI, with the built-in `docker` provider, through `77-devpod`)
  - `Claude Code` (through `63-anthropic`)
  - `Codex CLI` (through `65-codex`)
  - `Antigravity CLI` (through `67-antigravity`)
  - `Chromium` & `Chromium Driver` (through `85-chromium`)
  - `AWS CLI` (`aws`, through `87-aws-cli`)

## Usage

### Install into an existing project

Run the following command in your project root to install the `.devcontainer` directory:

```sh
curl -fsSL --retry 3 --retry-all-errors https://raw.githubusercontent.com/nishidayuya/dot-devcontainer/main/install.sh | sh
```

To pin a specific version, set `DOT_DEVCONTAINER_REF` to a tag from the
[tag list](https://github.com/nishidayuya/dot-devcontainer/tags), and fetch
`install.sh` from that same ref so that the installer and the installed files
stay in sync:

```sh
DOT_DEVCONTAINER_REF=v4.0.0
curl -fsSL --retry 3 --retry-all-errors "https://raw.githubusercontent.com/nishidayuya/dot-devcontainer/$DOT_DEVCONTAINER_REF/install.sh" |
  DOT_DEVCONTAINER_REF="$DOT_DEVCONTAINER_REF" sh
```

`DOT_DEVCONTAINER_REF` accepts any Git ref — a tag, a branch name, or a commit
SHA. It defaults to `main`.

For [`git-cococo`](https://github.com/nishidayuya/git-cococo) junkies:

```sh
DOT_DEVCONTAINER_REF="$(git ls-remote https://github.com/nishidayuya/dot-devcontainer.git refs/heads/main | awk '{print($1)}')" && git cococo sh -eux -c "curl -fsSL --retry 3 --retry-all-errors https://github.com/nishidayuya/dot-devcontainer/raw/$DOT_DEVCONTAINER_REF/install.sh | DOT_DEVCONTAINER_REF=$DOT_DEVCONTAINER_REF sh"
```

### Upgrading from a version without `settings.d`

Versions before `settings.d` kept the allowed hosts and networks in
`.devcontainer/allow_hosts.d/` and `.devcontainer/allow_networks.d/`, ran the
scripts in `initialize_command.d/` and `post_start_command.d/`, and installed
Ruby, Claude Code, Antigravity CLI, Chromium, the Dev Container CLI and the
DevPod CLI in the `Dockerfile`. To move such a project over:

1. Run `install.sh` of the new version in the project root, as in
   [Install into an existing project](#install-into-an-existing-project).
   Fetch `install.sh` from the same ref, since only the new one carries the old
   settings over: it turns each `allow_hosts.d/<name>` into
   `settings.d/<name>/allow_hosts` and each `allow_networks.d/<name>` into
   `settings.d/<name>/allow_networks`, prints `Moved ...` for each of them, and
   keeps `.env.additional`. Scripts you added to `initialize_command.d/` or
   `post_start_command.d/` are not carried over; put them back as
   `settings.d/<name>/initialize_command` or `post_start_command`.

2. Bring `settings.d/` in line with `settings.d.example/`. The carried-over
   directories keep their old names, such as `00-github`, and hold nothing but
   `allow_hosts` or `allow_networks`, so nothing installs the tools the old
   `Dockerfile` did. If you used the old example files unchanged, delete them
   and copy the new examples instead, keeping the settings of your own:

   ```sh
   cd .devcontainer/settings.d
   # Check with ls first that these are the unchanged old examples.
   rm -r 00-github 01-cdn-fastly 02-gitlab 10-package-manager-rubygems 14-nodejs \
     15-package-manager-npm 16-anthropic 20-google 21-antigravity 30-debian \
     40-docker 50-mise 50-private-classA 50-private-classB 50-private-classC \
     60-microsoft 70-git-scm 80-rust
   # The tools and hosts the old version came with
   for d in 13-debian 15-mise 23-private-class-a 25-private-class-b \
     27-private-class-c 33-cdn-fastly 35-google 37-microsoft 43-ruby 53-github \
     57-gitlab 63-anthropic 67-antigravity 73-docker 75-devcontainer-cli \
     77-devpod 85-chromium; do
     cp -Rp "../settings.d.example/$d" .
   done
   ```

   If you edited an old example, rename its directory to the new name instead,
   and copy the scripts it lacks from the new example. The old names map to the
   new ones as follows; `10-package-manager-rubygems` and
   `15-package-manager-npm` are now part of `43-ruby` and `45-nodejs`.

   | Old                           | New                  |
   | ----------------------------- | -------------------- |
   | `00-github`                   | `53-github`          |
   | `01-cdn-fastly`               | `33-cdn-fastly`      |
   | `02-gitlab`                   | `57-gitlab`          |
   | `10-package-manager-rubygems` | `43-ruby`            |
   | `14-nodejs`                   | `45-nodejs`          |
   | `15-package-manager-npm`      | `45-nodejs`          |
   | `16-anthropic`                | `63-anthropic`       |
   | `20-google`                   | `35-google`          |
   | `21-antigravity`              | `67-antigravity`     |
   | `30-debian`                   | `13-debian`          |
   | `40-docker`                   | `73-docker`          |
   | `50-mise`                     | `15-mise`            |
   | `50-private-classA`           | `23-private-class-a` |
   | `50-private-classB`           | `25-private-class-b` |
   | `50-private-classC`           | `27-private-class-c` |
   | `60-microsoft`                | `37-microsoft`       |
   | `70-git-scm`                  | `17-git-scm`         |
   | `80-rust`                     | `47-rust`            |

   `45-nodejs`, `47-rust` and `17-git-scm` were not installed by the old
   `Dockerfile` either, so the loop above leaves them out. Copy them if you want
   Node.js, Rust or a Git built from source in the image.

3. Rebuild the container, since both the image and `devcontainer.json` have
   changed: `Dev Containers: Rebuild Container` in VS Code, or for DevPod:

   ```sh
   devpod up . --recreate
   ```

   Do not pass `--reset`, which removes the workspace sources too.

If the DevPod workspace was created from a Git repository rather than a local
folder, `.devcontainer` lives in the clone inside the workspace. Do the first
two steps in the project repository, commit, and bring the change into the
workspace before rebuilding. `settings.d/` is not tracked by git, so it has to
be prepared inside the workspace as well.

### Preparing `DOT_DEVCONTAINER_HOME`

This Dev Container does not mount your host home directory. Instead, prepare a
separate directory that holds only the files you want to share with the
container, and point `DOT_DEVCONTAINER_HOME` at it:

```sh
mkdir -p ~/dev_container_home
export DOT_DEVCONTAINER_HOME="$HOME/dev_container_home"
```

Put the files and directories you want in the container home directory there:

```text
~/dev_container_home/
├── .claude/
├── .claude.json
├── .codex/
├── .gemini/
└── .gitconfig
```

`DOT_DEVCONTAINER_HOME` must be visible to the process that launches the
container (e.g. set it in your shell profile before starting VS Code), because
it is resolved on the host.

### Starting the Dev Container

1. Open your project in VS Code.
2. Run the `Dev Containers: Reopen in Container` command.
3. `.devcontainer/post_start_command.sh` runs automatically on start:
   - `.devcontainer/firewall.sh` applies the firewall rules (see [Firewall Configuration](#firewall-configuration)).
   - `.devcontainer/link-dev-container-home.sh` creates symlinks in the container home directory (`/home/vscode`) for every entry directly under `/dev_container_home`. Entries with the same name in the home directory are replaced by the symlinks.
   - Then the `post_start_command` script of every directory in `.devcontainer/settings.d/` runs (see [Settings](#settings)).

Before the container is created, `.devcontainer/initialize_command.sh` runs on
the **host**: it checks `DOT_DEVCONTAINER_HOME`, creates an empty
`.devcontainer/.env.additional` if there is none, and then runs the
`initialize_command` script of every directory in `.devcontainer/settings.d/`.

### Settings

Everything that differs from one workspace to another lives in
`.devcontainer/settings.d/`, one directory per setting, named
`{number}-{name}`. `.devcontainer/settings.d/` ships empty and is ignored by git,
so each workspace decides its own settings.
`.devcontainer/settings.d.example/` holds ready-made settings; copy the ones you
need, or all of them:

```sh
cp -Rp .devcontainer/settings.d.example/53-github .devcontainer/settings.d/
cp -Rp .devcontainer/settings.d.example/. .devcontainer/settings.d/
```

A setting directory may hold any of the following executable scripts. A missing
one is simply skipped.

| Script                | When and where it runs                                  | What it is for                                                                                |
| --------------------- | ------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| `allow_hosts`         | On start, inside the container                          | Print the hosts to allow through the firewall (see [Allowed hosts](#allowed-hosts)).          |
| `allow_networks`      | On start, inside the container                          | Print the networks to allow through the firewall (see [Allowed networks](#allowed-networks)). |
| `initialize_command`  | Before the container is created, on the host            | Prepare something on the host. Stick to POSIX `sh`, since the host may be macOS.              |
| `post_start_command`  | On start, inside the container, once the firewall is up | Set something up in the running container.                                                    |
| `run_at_docker_build` | While the image is built, as `vscode`                   | Install tools into the image. `sudo` is available, and the firewall does not apply yet.       |

It may also hold `dot.bashrc` and `dot.zshrc`, which interactive shells source
(see [Customizing the shell](#customizing-the-shell)). They are sourced rather
than executed, so they need not be executable.

The scripts of each kind run in directory name order, through
`.devcontainer/run-settings.sh`, and the first one that fails stops the rest.
Directory names may only contain letters, digits, `_` and `-`, which is the rule
`run-parts` applies to file names, so a copy such as `53-github.orig` is
ignored.

The example settings are:

| Directory             | Scripts                                                         | What it enables                                                   |
| --------------------- | --------------------------------------------------------------- | ----------------------------------------------------------------- |
| `13-debian`           | `allow_hosts`                                                   | Debian package repositories                                       |
| `15-mise`             | `allow_hosts`                                                   | `mise`                                                            |
| `17-git-scm`          | `allow_hosts`, `run_at_docker_build`                            | A newer Git, built from source with `mise` and asdf-git, and Rust |
| `23-private-class-a`  | `allow_networks`                                                | `10.0.0.0/8` (see [Allowed networks](#allowed-networks))          |
| `25-private-class-b`  | `allow_networks`                                                | `172.16.0.0/12`, including the host                               |
| `27-private-class-c`  | `allow_networks`                                                | `192.168.0.0/16`                                                  |
| `33-cdn-fastly`       | `allow_hosts`                                                   | The Fastly CDN, which serves Debian, Rust and RubyGems            |
| `35-google`           | `allow_hosts`                                                   | Google APIs                                                       |
| `37-microsoft`        | `allow_hosts`                                                   | The Microsoft and GitHub container registries                     |
| `43-ruby`             | `allow_hosts`, `run_at_docker_build`                            | Ruby, installed with `mise`, and RubyGems                         |
| `45-nodejs`           | `allow_hosts`, `run_at_docker_build`                            | Node.js, installed with `mise`, and npm                           |
| `47-rust`             | `allow_hosts`, `run_at_docker_build`                            | Rust (`rustc` and `cargo`), installed with `mise`                 |
| `53-github`           | `allow_hosts`, `post_start_command`                             | GitHub, and its SSH host keys in `~/.ssh/known_hosts`             |
| `57-gitlab`           | `allow_hosts`                                                   | GitLab.com                                                        |
| `63-anthropic`        | `allow_hosts`, `post_start_command`, `run_at_docker_build`      | Claude Code, and `claude update` on every start                   |
| `65-codex`            | `allow_hosts`, `post_start_command`, `run_at_docker_build`      | Codex CLI, updated by its installer on every start                |
| `67-antigravity`      | `allow_hosts`, `run_at_docker_build`                            | Antigravity CLI                                                   |
| `73-docker`           | `allow_hosts`                                                   | Docker Hub                                                        |
| `75-devcontainer-cli` | `run_at_docker_build`                                           | Dev Container CLI (`devcontainer`)                                |
| `77-devpod`           | `run_at_docker_build`                                           | DevPod CLI (`devpod`)                                             |
| `85-chromium`         | `run_at_docker_build`                                           | Chromium and Chromium Driver (`chromedriver`)                     |
| `87-aws-cli`          | `allow_hosts`, `run_at_docker_build`, `dot.bashrc`, `dot.zshrc` | AWS CLI v2 (`aws`) with tab completion, and AWS service endpoints |

Rebuild the container after adding or changing a `run_at_docker_build` script.
Only those scripts are part of the image build, so changing any other file in
`settings.d` does not invalidate the build cache.

### Using an NVIDIA GPU

`devcontainer.json` cannot ask for a GPU only on the hosts that have one:
`runArgs` with `--gpus all` makes the container fail to start on a host without
a GPU, and DevPod ignores `hostRequirements.gpu`. So the GPU is requested per
host instead, through the NVIDIA runtime and the environment variables in
`.devcontainer/.env.additional`, which `runArgs` passes to `--env-file`.

1. On the host, install the NVIDIA driver and the NVIDIA Container Toolkit, and
   make the NVIDIA runtime Docker's default:

   ```sh
   sudo nvidia-ctk runtime configure --runtime=docker --set-as-default
   sudo systemctl restart docker
   ```

2. Add the following to `.devcontainer/.env.additional` on that host:

   ```text
   NVIDIA_VISIBLE_DEVICES=all
   NVIDIA_DRIVER_CAPABILITIES=compute,utility
   ```

3. Rebuild the container, and check that `nvidia-smi` shows the GPU inside it.

On a host without the NVIDIA runtime, the variables are just ordinary
environment variables and do nothing. Note that the default runtime applies to
every container on the host, so any other container that sets
`NVIDIA_VISIBLE_DEVICES`, as the CUDA base images do, gets the GPUs as well.

### Customizing the shell

`~/.bashrc` ends with loops that source
`.devcontainer/settings.d/{number}-{name}/dot.bashrc` and then every file in
`~/.bashrc.local.d/`, each in alphabetical order, and `~/.zshrc` does the same
with `dot.zshrc` and `~/.zshrc.local.d/`. All of them are optional: a missing
one is simply skipped, and so is anything that is not a regular file. Because
they are sourced last, they can override the `mise` activation that the image
sets up.

The `dot.bashrc` and `dot.zshrc` files hold the project's shell settings. They
are read straight from the workspace, through `DOT_DEVCONTAINER_SETTINGS_PATH`
that `devcontainer.json` sets, so an edit takes effect in the next shell.

`~/.bashrc.local.d/` and `~/.zshrc.local.d/` hold your own settings, and come
after the project's so that they can override them. Because they live in the
home directory, the usual way to fill them is to put them in
`DOT_DEVCONTAINER_HOME` and let `link-dev-container-home.sh` symlink them in:

```text
~/dev_container_home/
└── .bashrc.local.d/
    └── 50-aliases
```

### Running a dev container from inside the container

Thanks to the `docker-in-docker` feature, a project's own `devcontainer.json`
can be built and started from inside this container with either CLI. The Dev
Container CLI and the DevPod CLI are installed by
`settings.d.example/75-devcontainer-cli` and `77-devpod`, so copy the one you
use into `settings.d`, along with `73-docker` and `37-microsoft` for the
registries:

```sh
devcontainer up --workspace-folder .
devpod up .
```

`77-devpod` registers the `docker` provider at image build time, so it is already
DevPod's default provider, so it targets the local Docker daemon and needs no
further setup. Enter the workspace from a shell:

```sh
devpod ssh <workspace>
```

Three DevPod defaults are changed for this template:

- The default IDE is `none` (`devpod ide use none`), because DevPod otherwise
  falls back to opening VS Code and there is none to open in here. Pass
  `--ide vscode --open-ide=false` to `devpod up` if you want its server backend
  installed so that you can attach to the workspace later.
- Telemetry (`TELEMETRY`), because the firewall blocks its endpoint anyway.
- Git credential and ssh signature forwarding (`SSH_INJECT_GIT_CREDENTIALS`,
  `GIT_SSH_SIGNATURE_FORWARDING`), because both work by editing `~/.gitconfig`
  inside the workspace. Here that file is a symlink into `/dev_container_home`,
  so DevPod would write through it into the configuration shared with the host
  and leave behind helpers pointing at paths that exist only inside the
  workspace. Re-enable them with `devpod context set-options` if you need git
  credentials forwarded and can live with that.

### Using the AWS CLI

`settings.d.example/87-aws-cli` installs AWS CLI v2 (`aws`) with `mise`, sets
up its tab completion in bash and zsh, and lets the firewall through to the AWS
service endpoints:

```sh
cp -Rp .devcontainer/settings.d.example/87-aws-cli .devcontainer/settings.d/
```

The AWS CLI reads its configuration and credentials from `~/.aws`, so put that
directory in `DOT_DEVCONTAINER_HOME` to share it with the container, or set the
`AWS_*` environment variables in `.devcontainer/.env.additional`.

AWS service endpoints differ by service and region, and their addresses rotate,
so `allow_hosts` allows the IP ranges that AWS publishes rather than a list of
domains. It takes the ranges of the `AMAZON` service and leaves out those of
`EC2` and `CLOUDFRONT`, which belong to AWS customers. The `S3` ranges stay,
because `aws s3` needs them, so every S3 bucket is reachable on ports 80 and
443 as well.

## Firewall Configuration

### Allowed hosts

The `allow_hosts` script of each setting prints domain names or IP addresses,
one per line. For example, `.devcontainer/settings.d/99-my-service/allow_hosts`:

```sh
#!/bin/sh

cat <<EOF
api.example.com
1.2.3.4
EOF
```

Each of those entries is granted ports 80 and 443 only. Remember to make the
script executable (`chmod +x`).

### Allowed networks

Whole networks are printed separately, by `allow_networks` scripts, one IPv4
address or CIDR block per line. Unlike an `allow_hosts` entry, a network
printed here is allowed on **every port and every protocol** — which is what
reaching a local service takes, since it is as likely to sit on 5432, 3000 or
11434 as on 443. Domain names are rejected: a network has to be a fixed range,
not something resolved once at startup. Comments and blank lines are ignored.

`.devcontainer/settings.d.example/` holds the private ranges of RFC 1918 in
three settings, one range each; copy the ones you need to make the local
network reachable:

```sh
cp -Rp .devcontainer/settings.d.example/*-private-class-* .devcontainer/settings.d/
```

| Directory            | Network          |
| -------------------- | ---------------- |
| `23-private-class-a` | `10.0.0.0/8`     |
| `25-private-class-b` | `172.16.0.0/12`  |
| `27-private-class-c` | `192.168.0.0/16` |

`172.16.0.0/12` matters even when no LAN is involved: the container's default
gateway is the Docker bridge (usually `172.17.0.1`), so this is what lets it
reach a service published on the host, and the bridge that `docker-in-docker`
gives nested containers falls in the same range.

### Reaching the host

`devcontainer.json` passes `--add-host=host.docker.internal:host-gateway` to
`docker run`, so `host.docker.internal` resolves to the host's address on the
Docker bridge. Docker Desktop provides the name on its own, but Docker Engine on
Linux does not without this. Since that address is in `172.16.0.0/12`, every
port on it is reachable through the firewall once `25-private-class-b` is in
`settings.d/`:

```sh
curl http://host.docker.internal:3000/
```

The service on the host has to listen on that address, though. One bound to
`127.0.0.1` only, as many dev servers are by default, cannot be reached from the
container; bind it to `0.0.0.0` or to the bridge address instead. A firewall on
the host, such as `ufw`, may also need to let the bridge in.

The link-local range `169.254.0.0/16` is deliberately left out: it carries the
cloud metadata service (`169.254.169.254`), which hands instance credentials to
anything that asks it.

This does trade away part of what an allowlist buys — every host on the local
network becomes reachable on every port. Delete one of the `*-private-class-*`
directories to close off that range, or all three to keep the container confined
to the hosts printed by `allow_hosts`.

Note that only outbound traffic is filtered at all: the `INPUT` chain is left
open, so connecting **into** the container from the host has always worked and
is unaffected by any of this.

### Applying changes

To apply changes to `allow_hosts` or `allow_networks` inside the container, run:
```bash
.devcontainer/firewall.sh
```

## Prerequisites

- Docker Desktop or Docker Engine
- Visual Studio Code
- [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension
- The container requires `NET_ADMIN` capability. It may not work in some restricted environments.
- To use an NVIDIA GPU from inside the container, the host needs the NVIDIA driver and the [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html). See [Using an NVIDIA GPU](#using-an-nvidia-gpu).

## License

See [LICENSE.txt](LICENSE.txt).
