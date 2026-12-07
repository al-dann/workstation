# Checks

## Security check (`posture`)

`posture` (in [`bin/`](../bin/posture), on PATH) reports this machine's security state. It is
read-only: it changes nothing, never uses `sudo`, and prints names and paths but never secret
values. Run it when you like; it is not part of shell startup.

```sh
posture             # about a second
posture --updates   # also lists pending OS updates (network, 10-30 s)
```

Each line is `PASS`, `WARN`, `INFO` or `SKIP`; the exit code is the number of `WARN`s.

| Where | Checks |
|-------|--------|
| macOS | FileVault, firewall and stealth mode, Gatekeeper, SIP, automatic security and XProtect updates (and whether the MDM manages them), screen lock, SSH server listening, MDM enrolment |
| Fedora standalone | LUKS disk encryption, firewalld, SELinux, dnf-automatic |
| OrbStack guest | SELinux; disk and firewall are skipped (the Mac provides them) |
| Everywhere | `~/.ssh` and key permissions, keys without a passphrase (FIDO2 `-sk` keys noted), gcloud default credentials (key file vs user login vs impersonation), service-account key files in `~` or `~/Downloads`, `gh` token in the keyring or a plain file, `~/.git-credentials`, `~/.netrc`, Docker registry logins stored in the config file, secret-looking environment variable names, permissions of `local.zshenv`/`local.zsh` |

On a company laptop it only reports; settings managed by the MDM are labelled as such and are
fixed through IT. Commands that turn out to need admin rights report `SKIP`, never a false `PASS`.

## Setup check (`zsh-doctor`)

`zsh-doctor` (in [`bin/`](../bin/zsh-doctor), on PATH) checks that this machine is set up as
the setup guides describe. It starts one login shell with a clean environment, as a new terminal
window does, and reports what that shell gets: `ZDOTDIR`, PATH order (Homebrew before
`/usr/bin`, `~/go/bin` present), plugins, startup errors, and every tool found twice on PATH
(a copy under `~` next to a package manager's breaks the one-owner rule). It also checks the
files `install.sh` manages, startup files in `~` that zsh no longer reads, the login shell,
local file permissions, git identity and signing, the SSH baseline include's position, and
on the Mac Ghostty's Alt+C setting when the keyboard layout is not US.
Read-only like `posture`: it never prints file contents, and the exit code is the number of
`WARN`s.

## Development

Checks follow one rule: **guards** run on every commit, **judgements** run on demand.

| Set | When | Hooks |
|-----|------|-------|
| Guards | every commit (`pre-commit install`) | gitleaks, private keys, large files, case conflicts, merge markers, YAML/TOML/JSON parse, shebangs, whitespace/EOF, `zsh -n`, Markdown links and anchors, conventional commit messages, blocks on committing `local.zsh`, `local.zshenv`, `.claude/`, `.copilot/`, `.gemini/`, `.local/`, `plugins/`, and on identity/credentials in `git/config` |
| Judgements | `pre-commit run --hook-stage manual --all-files` | shellcheck, shfmt (diff and write), actionlint, status line, posture, zsh-doctor, tools-outdated and `orb` wrapper tests |

```sh
pre-commit install                                      # guards on commit + commit-msg
pre-commit run --hook-stage manual --all-files          # everything, as CI runs it
pre-commit run --hook-stage manual shfmt-write --all-files   # reformat claude/*.sh
```

CI (`.github/workflows/checks.yml`) runs the full set on every push to `main` and every PR,
so `--no-verify` does not skip anything. Hook revisions are frozen to commit SHAs; update
them with `pre-commit autoupdate --freeze` (check gitleaks by hand: its newest tag may not
be on the default branch).

This repo is a baseline for a new machine; individual repositories keep their own
`.pre-commit-config.yaml` and `.gitignore` on top.
