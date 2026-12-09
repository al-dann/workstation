# New Mac (personal)

Follow the steps in order: each one needs the one before. Use Terminal.app until Ghostty
is installed in step 3.

## 1. Homebrew

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

The installer ([brew.sh](https://brew.sh)) asks for your password and installs Apple's
Command Line Tools, which bring `git`. When it finishes it prints *Next steps* that append a
`brew shellenv` line to a `.zprofile`. **Skip them.** Run only this, in the current window:

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
```

From step 2 on, `.zshenv` finds Homebrew in every new shell by itself. If you already ran
the *Next steps*, the line went to `~/.zprofile` (before step 2; `install.sh` flags it) or
to this repo's `.zprofile` (after step 2, because the installer follows `ZDOTDIR`;
`zsh-doctor` flags it). Delete `~/.zprofile`, or undo the repo change with
`git -C ~/.config/workstation checkout -- .zprofile`.

## 2. The config

```sh
git clone https://github.com/al-dann/workstation ~/.config/workstation
```

HTTPS, because there is no SSH key yet; step 5 switches the remote to SSH.

```sh
~/.config/workstation/install.sh --dry-run    # shows what it would do
~/.config/workstation/install.sh
```

It links `~/.config/zsh` to the checkout, creates `~/.zshenv`, `~/.gitconfig` and
`~/.ssh/config` where they don't exist, and links `~/.config/git/config` and
`~/.config/git/ignore` ([details](git-ssh.md#what-installsh-sets-up)). It
never overwrites: anything in the way is printed as an `ACTION` line, with exit status 1.
Fix each one and run it again until it ends with `Done`. On a new Mac the usual one is
`~/.zprofile`, written by Homebrew or OrbStack: zsh no longer reads it once this config is
in place, and `.zshenv` already does what its lines did, so delete it.

Open a new window. The first start downloads the plugins (a few seconds, once).

## 3. Packages

```sh
brew install git jq neovim bat eza fd fzf ripgrep zoxide starship direnv lf go shellcheck gh
brew install --cask ghostty orbstack gcloud-cli
brew install --cask font-jetbrains-mono-nerd-font   # for VS Code's terminal and Terminal.app; Ghostty has the icons built in
```

Homebrew owns these tools, and `bubu` updates them all ([aliases](tools.md#package-manager-aliases)).
Never `go install` one of them as well: `~/go/bin` comes first on PATH, so that copy silently
wins (`zsh-doctor` reports any tool found twice).
macOS's own zsh 5.9 is used; Homebrew's zsh is not needed.

Python and Python CLI tools come from uv, not Homebrew ([Python](tools.md#python)):

```sh
install-uv                          # pinned uv into ~/.local/bin (checksum, attestation if gh is logged in)
uv python install 3.15 --default    # python, python3, python3.15 in ~/.local/bin
uv tool install pre-commit==4.7.0   # the version CI pins (.github/workflows/checks.yml)
```

Quit Terminal.app and continue in Ghostty. New shells pick up the new tools (prompt,
fzf keys, `eza`, ...).

## 4. Go tools

The Go CLIs in [`tools/gup.json`](../tools/gup.json) come from `go install` and are updated with
[`gup`](https://github.com/nao1215/gup), even though Homebrew carries most of them. That keeps
one set, at the same versions, on every machine (Mac, OrbStack guests, company laptop) and
one updater for it. Don't `brew install` any of them as well.

```sh
go install github.com/nao1215/gup@latest
gup import --file="$ZDOTDIR/tools/gup.json"   # the shared set, at the recorded versions
gup update                                    # then the latest of each
```

`gup import` prints a line only as each tool finishes, and cosign's first build takes
several minutes; `--timeout 20m` turns a stall into an error that names the `go install`
to retry. Then check the binaries for known vulnerabilities (one binary per run; exit
status 3 means findings):

```sh
for b in ~/go/bin/*; do echo "== ${b##*/}"; govulncheck -mode=binary "$b"; done
```

`tenv`, in the set, owns `terraform`, `tofu`, `terragrunt`, `terramate` and `atmos`: don't
install those with Homebrew, nor Homebrew's `tenv`. Policy for the set: [Go tools](tools.md#go-tools).

## 5. Git identity and signing

One SSH key per machine, for GitHub and for signing commits. A private key never leaves the
machine it was made on.

```sh
ssh-keygen -t ed25519 -C "$USER@$(hostname -s)"
```

Give it a passphrase; the SSH baseline stores it in the macOS keychain the first time the
key is used. On GitHub (Settings → SSH and GPG keys → New SSH key) add
`~/.ssh/id_ed25519.pub` **twice**: as an *Authentication Key* and as a *Signing Key*.
Without the second, GitHub shows your signed commits as *Unverified*.

Add a GitHub block to `~/.ssh/config`, **above** the `Match all` lines `install.sh` wrote
there (ssh keeps the first value it finds, so the baseline below only fills gaps):

```
Host github.com
  IdentityFile ~/.ssh/id_ed25519.pub   # the public key is enough: the agent holds the private one
  IdentitiesOnly yes
```

Fill in `~/.gitconfig` (`install.sh` created it nearly empty; it overrides the shared
[`git/config`](../git/config)). For the email, your GitHub no-reply address (GitHub →
Settings → Emails) keeps your own address out of public commits:

```ini
[user]
	name = Your Name
	email = 12345678+you@users.noreply.github.com
	signingkey = ~/.ssh/id_ed25519.pub
[gpg]
	format = ssh
[gpg "ssh"]
	allowedSignersFile = ~/.config/git/allowed_signers   # lets `git log --show-signature` verify
[commit]
	gpgsign = true
[tag]
	gpgsign = true
```

```sh
echo "$(git config user.email) $(<~/.ssh/id_ed25519.pub)" >| ~/.config/git/allowed_signers
```

(`>|` because this config sets `NO_CLOBBER`, which makes `>` refuse to replace a file.)

Switch this repo to SSH, then check:

```sh
git -C ~/.config/workstation remote set-url origin git@github.com:al-dann/workstation.git
ssh -T git@github.com    # "Hi <you>! You've successfully authenticated ..."
```

Then the CLIs: `gh auth login` (its token goes to the keychain), and gcloud with your own
login plus impersonation, see [gcloud without key files](tools.md#gcloud-without-key-files).

## 6. Ghostty and OrbStack

Ghostty: with a non-US keyboard layout, `Alt+C` (fuzzy `cd`) needs one line in
`~/.config/ghostty/config` (why: [Keybindings](shell.md#keybindings)):

```
keybind = alt+c=esc:c
```

OrbStack: its setup appends `source ~/.orbstack/shell/init.zsh` to `$ZDOTDIR/.zprofile`,
which after step 2 is this repo's file (`git -C ~/.config/workstation status` shows `.zprofile`
modified; `zsh-doctor` flags it). The line is not needed: `.zshenv` puts `orb` on PATH and
adds its completions. Undo it with `git -C ~/.config/workstation checkout -- .zprofile`; OrbStack
does not add it again once removed. A colour theme per machine:
[OrbStack machines in Ghostty](shell.md#orbstack-machines-in-ghostty).

Guests use the Mac's SSH agent, which is empty after a restart. With OrbStack installed, the
first Mac shell after login loads every key whose passphrase is in the keychain
(`ssh-add --apple-load-keychain`, in [`os/darwin.zsh`](../os/darwin.zsh)), so open a Mac window
before pushing from a guest. Every guest can use every key in that agent: guests are not
isolated from one another's credentials.

## 7. Optional

- Claude Code: the native installer (a binary in `~/.local/bin`), then its
  [status line](shell.md#claude-code-status-line): `bash ~/.config/workstation/claude/install.sh`.
- `lf` icons, pinned to a release tag. lf shows them only with `set icons true` in its `lfrc`:

  ```sh
  mkdir -p ~/.config/lf
  curl -fsSL https://raw.githubusercontent.com/gokcehan/lf/r42/etc/icons.example -o ~/.config/lf/icons
  echo 'set icons true' >>| ~/.config/lf/lfrc
  ```

- Changing this repo: `pre-commit install` in `~/.config/workstation` ([Development](checks.md#development)).

## 8. Check

```sh
zsh-doctor   # this setup, as described here
posture      # security: FileVault, firewall, keys, credentials
```

`zsh-doctor` should end with `0 warning(s)`. `INFO` lines for `git` and `jq` found twice
are expected: Homebrew's copies win over Apple's.
