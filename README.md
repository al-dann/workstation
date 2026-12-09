# workstation

Configuration for the machines I work on (zsh, git and SSH baselines, pinned Go and Python
tooling, setup and security checks), for four targets, from one repo. It is cloned as
`~/.config/workstation`, and `install.sh` links `~/.config/zsh`, where zsh loads its config
(`ZDOTDIR`), to the checkout. The docs use `~/.config/zsh` in paths, which works either way; machines
set up before the rename have the checkout itself there:

| Target | Notes | Setup |
|--------|-------|-------|
| macOS, personal laptop | Admin rights, Homebrew | [New Mac](docs/setup-mac-personal.md), step by step |
| macOS, company laptop | No admin rights, externally managed; everything installs under `$HOME` | [Company laptop](docs/setup-mac-company.md), step by step |
| Fedora, OrbStack guest | Reached with `orb -m <machine>` from the macOS host | [New OrbStack guest](docs/setup-orbstack-guest.md), step by step |
| Fedora, standalone | Same as the guest, plus fonts | [Fedora standalone](docs/setup-fedora.md) |

The config never assumes a tool is installed: every external tool is guarded, so a
fresh or locked-down machine gets a working shell and gains features as tools appear.

## Layout

| File | Loaded by | Purpose |
|------|-----------|---------|
| `.zshenv` | every zsh | Environment only: XDG, editor, Go, PATH (incl. Homebrew prefix detection) |
| `.zprofile` | login shells | macOS: restores PATH order after `path_helper` (incl. `local.zshenv` entries) |
| `.zshrc` | interactive shells | Terminal, history, completion, then the files below |
| `aliases.zsh`, `fzf.zsh`, `bindings.zsh`, `plugins.zsh`, `prompt.zsh` | `.zshrc` | Modules |
| `os/linux.zsh` | `.zshrc` on Linux | dnf update aliases |
| `os/orbstack.zsh` | `.zshrc` inside an OrbStack guest | `DOCKER_HOST` for the host's engine |
| `os/darwin.zsh` | `.zshrc` on macOS | brew update aliases; SSH keys into the agent after a restart (OrbStack); `orb` in Ghostty: colour theme per OrbStack machine |
| `local.zshenv` | end of `.zshenv` (every zsh) | Machine-local environment: proxy, CA bundle, `GOPRIVATE` (git-ignored; see `local.zshenv.example`) |
| `local.zsh` | `.zshrc`, last | Machine-local interactive overrides (git-ignored; see `local.zsh.example`) |
| `tools/gup.json` | `gup import --file=...` | Go CLI tools every machine gets; versions are the baseline |
| `bin/install-uv` | you, once per machine and after a pin change (on PATH) | uv at the pinned version and checksum, into `~/.local/bin` |
| `uv/uv.toml` | uv (via the `~/.config/uv/uv.toml` symlink) | uv defaults: uv-installed Pythons only, no implicit downloads, 7-day cooldown |
| `git/ignore`, `git/config` | git (via `~/.config/git/` symlinks) | Global gitignore and git defaults; `~/.gitconfig` overrides |
| `ssh/baseline.conf` | `~/.ssh/config` (`Include` at the end) | SSH client defaults |
| `install.sh` | you, once per machine | Links and bootstrap files; never overwrites |
| `bin/posture` | you, on demand (on PATH) | Read-only security check |
| `bin/zsh-doctor` | you, on demand (on PATH) | Read-only check that this config is installed as the docs describe |
| `bin/tools-outdated` | you, before raising pins (on PATH) | Read-only: every version pinned here against the newest upstream release at least 7 days old |

## Documentation

| Doc | Contents |
|-----|----------|
| [Tools](docs/tools.md) | Go tools, Python, gcloud without key files, package manager aliases |
| [Git and SSH](docs/git-ssh.md) | What `install.sh` sets up: bootstrap, git baseline and identities, SSH baseline |
| [Shell](docs/shell.md) | Plugins, keybindings, history, Starship, OrbStack machines in Ghostty, Claude Code status line |
| [Checks](docs/checks.md) | `posture`, `zsh-doctor`, development checks and CI |

## Updating a machine

macOS and standalone Fedora pull; OrbStack guests use the Mac's checkout and skip the pull.

```sh
old=$(git -C ~/.config/zsh rev-parse HEAD)
git -C ~/.config/zsh pull                    # fast-forward only (git/config)
git -C ~/.config/zsh diff --stat "$old" HEAD # what changed
```

Then, by what changed:

| Changed | Do |
|---------|----|
| anything | Start a new shell. Plugins whose pinned SHA changed are fetched again |
| `install.sh` | Run it again, in each OrbStack guest too (idempotent; adds new links) |
| `local.zshenv.example`, `local.zsh.example` | `git -C ~/.config/zsh diff "$old" HEAD -- '*.example'`; copy what applies into the local files |
| `tools/gup.json` | `gup import --file="$ZDOTDIR/tools/gup.json"`, then `gup update`: import installs the recorded versions, which can be older than this machine's |
| `bin/install-uv` | `install-uv`, in each OrbStack guest too (`zsh-doctor` warns when uv is older than the pin) |

Packages themselves: `bubu` / `dnfur` (see [aliases](docs/tools.md#package-manager-aliases)), `gup update`
([Go tools](docs/tools.md#go-tools)) and `uv tool upgrade --all` ([Python](docs/tools.md#python)). Then `zsh-doctor`: a package update can rewrite a startup file
(Homebrew, OrbStack) or add a second copy of a tool.

## Credits and licence

This started from [radleylewis/zsh](https://github.com/radleylewis/zsh) by Radley
Sidwell-Lewis: its modular layout (aliases, bindings, fzf, plugins, prompt, Starship) is still
the core, extended and largely rewritten for the targets above. MIT licence, keeping both
copyright lines: [LICENSE](./LICENSE).
