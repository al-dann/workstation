# Tools

## Go tools

Rule: one owner per tool. The tools in `tools/gup.json` come from `go install` (updated with
`gup`) on every machine, even where the package manager carries them: one set, the same versions
everywhere, one updater. Everything else comes from the package manager where it carries it,
otherwise from `go install` (`fzf`, `direnv`, `lf` without Homebrew). Never both: `~/go/bin` is
first on PATH and silently wins.

Each machine updates at its own pace with `gup update`, which writes nothing to the repo.
`tools/gup.json` is the set every machine gets: adding or removing a tool, or raising the recorded
versions, is a repo change on a branch with a PR. Tools only one machine needs are installed with
`go install` and stay out of it. `gup export --output` prints this machine's set as a starting
point; drop its machine-only tools before committing.

Raising pins: `tools-outdated` lists every version pinned in this repo (`tools/gup.json`,
`bin/install-uv` with the new checksums, the plugin SHAs, the pre-commit pin, and the Go,
Nerd Font and lf versions in the setup guides) against the newest upstream release that is at
least 7 days old, the cooldown dependabot uses for Actions and hooks. A `bump` line is a pin
to raise on a branch, after reading the release notes; `MOVED` means a plugin tag no longer
points at the pinned commit. Nothing updates or merges on its own.

## Python

Rule: uv owns Python. It installs the interpreters (`uv python install`), each project's
`.venv` (`uv sync`), Python CLI tools (`uv tool install`) and runs single-file scripts
(`uv run`, PEP 723). Never `pip install` outside a venv: `PIP_REQUIRE_VIRTUALENV` (in
`.zshenv`) makes any `pip` refuse to run outside one. uv itself is pinned in `bin/install-uv` (version and
SHA-256 per platform), like the Go tools: raising the pin is a repo change on a branch, with a
release at least 7 days old. `uv self update` doesn't apply: re-run `install-uv`.

Other Pythons on a machine, and why they stay:

| Python | Owner | Note |
|---|---|---|
| `~/.local/bin/python3` | uv | First on PATH; the one you get |
| `/Library/Frameworks/Python.framework` (`/usr/local/bin/python3`) | gcloud (tarball install, macOS) | gcloud installs it, builds `~/.config/gcloud/virtenv` on it, and `gcloud components update` reinstalls it if missing. Don't remove it, and don't set `CLOUDSDK_PYTHON`: that skips the virtenv. Without admin rights it can't be installed: `CLOUDSDK_PYTHON` names uv's Python instead ([company laptop](setup-mac-company.md#6-gcloud)) |
| `~/google-cloud-sdk/platform/bundledpythonunix` | gcloud (tarball install, Linux) | The launcher picks it before anything on PATH; nothing to do |
| `/usr/bin/python3` | macOS (Xcode CLT) / Fedora | System's; dnf needs Fedora's |
| Homebrew `python@3.x` | Homebrew, as a dependency | Not installed on request; `brew uses --installed python@3.x` shows what pulls it in |

`uv/uv.toml` sets `python-preference = "only-managed"`, so uv never picks one of those up by
accident, and `python-downloads = "manual"`, so a project asking for a version not installed
yet fails instead of downloading one. Install versions deliberately. gcloud brings its own Python
(table above), so it doesn't constrain uv's default. When a package isn't ready for the default
yet (no wheel for it, or a `requires-python` cap), keep that project on the previous minor:
`uv python install 3.14`, then `uv python pin 3.14` in the project.

Per project: `.python-version` (`uv python pin <version>`), `requires-python` in `pyproject.toml`,
`uv.lock` committed, `uv sync --locked` in CI. For a venv activated on `cd`, a project's `.envrc`
with `export VIRTUAL_ENV=$PWD/.venv; PATH_add .venv/bin`; direnv's `layout uv` also runs
`uv sync` on every `cd`, i.e. may build packages (run their code) when you enter a directory.

The cooldown (`exclude-newer = "7 days"`) is recorded in a project's `uv.lock` as
`exclude-newer-span = "P7D"`. Anyone locking without it re-resolves the lock, so in a shared or
client repo that doesn't adopt it, opt out in that repo's `.envrc`: `export UV_EXCLUDE_NEWER=false`.
For one package that needs an urgent fix: `--exclude-newer-package <name>=false`.

OrbStack guests: a `.venv` created on the Mac under `/Users` points at the Mac's interpreter and
doesn't run in the guest; give the guest its own (`UV_PROJECT_ENVIRONMENT=.venv-linux` for that
project). The uv cache (`~/.cache/uv` in the guest) and `/Users` are different filesystems, so
uv copies instead of cloning files (`UV_LINK_MODE=copy` silences its warning).

## gcloud without key files

Use your own login plus service-account impersonation instead of downloaded service-account
keys; credentials are short-lived and nothing sits on disk to leak:

```sh
gcloud auth login
gcloud auth application-default login --impersonate-service-account=SA@PROJECT.iam.gserviceaccount.com
gcloud config configurations create <client-project>   # one configuration per client/project
gcloud config set auth/impersonate_service_account SA@PROJECT.iam.gserviceaccount.com
```

You need `roles/iam.serviceAccountTokenCreator` on the service account. Separate configurations
keep clients apart: `gcloud config configurations activate <name>`, or per directory with
`export CLOUDSDK_ACTIVE_CONFIG_NAME=<name>` in that project's `.envrc`.

## Package manager aliases

Update and maintenance only; install and search are typed in full. Names from oh-my-zsh's brew
and dnf plugins. Defined only where the package manager is installed.

| Step | macOS (`os/darwin.zsh`) | Fedora (`os/linux.zsh`) |
|------|-------------------------|-------------------------|
| Refresh metadata | `bu` | `dnfmc` |
| List pending upgrades | `bo` | `dnfcu` (exit status 100 if any) |
| Refresh, then list | `bubo` | |
| Upgrade | `bup` | `dnfu` |
| Refresh, list, upgrade | `bubu` | `dnfur` (refresh, upgrade) |
| Upgrade incl. self-updating casks, then clean up | `bugbc` | |
| Remove unneeded dependencies | `ba` | `dnfa` |
| Clean caches | `bcn` | `dnfc` |
| Check for problems | `bdr` | |

`brew upgrade` and `brew outdated` refresh metadata themselves once it is 24 h old, dnf once a
repo's `metadata_expire` (48 h by default) has passed; the refresh aliases force it. Casks marked
`auto_updates` (gcloud-cli, OrbStack, Ghostty) are skipped by `bup` and upgraded by `bugbc`.
