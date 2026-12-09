# macOS — company laptop (no admin)

A managed Mac without admin rights, used with the company identity only: no personal git,
GitHub or cloud credentials on it. Everything installs under `$HOME`; nothing here needs
`sudo`. Check the company's software policy first: endpoint protection may block or report
unsigned binaries.

Follow the steps in order: each one needs the one before. Use Terminal.app until Ghostty is
installed in step 4. Where a step matches the [personal Mac](setup-mac-personal.md), it links
there instead of repeating it.

## 0. What the machine has

```sh
uname -m                                          # arm64 (Apple Silicon): the commands below assume it
id -Gn | tr ' ' '\n' | grep -qx admin && echo admin || echo "no admin"
xcode-select -p                                   # an error: no Command Line Tools yet (step 1)
command -v brew                                   # nothing: no Homebrew yet (step 3)
```

Is there a TLS-intercepting proxy?

```sh
curl -sSI https://github.com | head -1            # HTTP/2 200 (a proxy error page or a TLS error: ask IT for the proxy)
echo | openssl s_client -connect proxy.golang.org:443 -servername proxy.golang.org 2>/dev/null |
  openssl x509 -noout -issuer                     # Google Trust Services; a company name means interception
```

Without interception, skip every *Proxy* note below. With it, export the proxy and CA
variables from [`local.zshenv.example`](../local.zshenv.example) in the current window now,
before anything downloads; step 2 makes them permanent.

## 1. Command Line Tools (git)

```sh
git --version
```

On a Mac without the Command Line Tools, `/usr/bin/git` is a stub: it opens a dialog offering
to install them. Choose **Install**. It needs no admin rights and takes 15 minutes or more.

Wait until it finishes, and run nothing else that uses git (the clone, `install.sh`, a new
window) before it does: `command -v git` already succeeds on the stub. Done when
`git --version` prints `git version ... (Apple Git-...)`. Apple's git is used here; Homebrew's
is not needed.

## 2. The config

```sh
git clone https://github.com/al-dann/workstation ~/.config/workstation
git -C ~/.config/workstation remote set-url --push origin no-push
```

The checkout stays anonymous HTTPS and pull-only: changes to this repo are made from the
personal Mac, never with company credentials. `git -C ~/.config/workstation remote -v` shows
`no-push` for push.

Machine-local settings go in `local.zshenv` (git-ignored), before `install.sh` and the first new
window, so every shell and the plugin download use them:

```sh
cp ~/.config/workstation/local.zshenv.example ~/.config/workstation/local.zshenv
chmod 600 ~/.config/workstation/local.zshenv
```

Edit it: uncomment the proxy and CA lines if step 0 found a proxy, and add

```sh
export HOMEBREW_CASK_OPTS="--appdir=$HOME/Applications"   # casks never target /Applications, upgrades included
```

The file is loaded only if you own it and it is not group- or world-writable.

```sh
~/.config/workstation/install.sh --dry-run    # shows what it would do
~/.config/workstation/install.sh
```

As on the [personal Mac](setup-mac-personal.md#2-the-config): it links `~/.config/zsh` to the
checkout and never overwrites; fix each `ACTION` line and run it again until it ends with
`Done`. Open a new window. The first start downloads the plugins.

## 3. Homebrew in `~/homebrew`, and packages

Homebrew's installer needs admin rights, so this is a git clone into your home
([docs.brew.sh/Installation](https://docs.brew.sh/Installation), *Alternative installs*).
`.zshenv` finds `~/homebrew` by itself.

```sh
git clone https://github.com/Homebrew/brew ~/homebrew
eval "$(~/homebrew/bin/brew shellenv)" && brew update --force --quiet
```

Homebrew does not support this prefix, but most bottles on the list below are relocatable and
pour as is. Alternatives: Homebrew from the company's self-service portal, if it has one, or
an admin creating `/opt/homebrew` owned by you once (a supported prefix; no `sudo` after
that). Without Homebrew at all: [Without Homebrew](#without-homebrew).

```sh
brew install bat eza fd fzf ripgrep zoxide starship direnv lf go shellcheck gh
brew install --cask font-jetbrains-mono-nerd-font   # into ~/Library/Fonts
```

The personal list without `git` (Apple's, step 1), `jq` (macOS ships `/usr/bin/jq`) and
`neovim`. The long part is building from source: `eza` pulls in `openssl@4` (its build runs
the test suite), `direnv` pulls in `bash`, `gettext` and `ncurses`. Everything else pours.
Ghostty and gcloud come from their vendors (steps 4 and 6), not as casks: both update
themselves, and the `gcloud-cli` cask depends on a Homebrew Python that would build from
source here.

## 4. Ghostty

Download the `.dmg` from [ghostty.org/download](https://ghostty.org/download) and drag
Ghostty into `~/Applications` (`mkdir -p ~/Applications` first). It updates itself.

With a non-US keyboard layout, `Alt+C` (fuzzy `cd`) needs one line in
`~/.config/ghostty/config` (why: [Keybindings](shell.md#keybindings)):

```
keybind = alt+c=esc:c
```

Quit Terminal.app and continue in Ghostty.

## 5. Python

As on the personal Mac ([Python](tools.md#python)), plus 3.14 for gcloud (step 6):

```sh
install-uv                          # pinned uv into ~/.local/bin (checksum; attestation once gh is logged in, step 8)
uv python install 3.15 --default    # python, python3, python3.15 in ~/.local/bin
uv python install 3.14              # python3.14 in ~/.local/bin, for gcloud
uv tool install pre-commit==4.7.0   # the version CI pins (.github/workflows/checks.yml)
```

*Proxy*: see the uv lines in `local.zshenv.example` before `install-uv`.

## 6. gcloud

Google's macOS installer offers to install a Python into `/Library/Frameworks`, which needs
admin rights. Refuse it and point gcloud at uv's Python instead. Add to `local.zshenv`:

```sh
export CLOUDSDK_PYTHON="$HOME/.local/bin/python3.14"   # a version gcloud supports; open a new window after
```

Then, in a new window, the tarball from
[cloud.google.com/sdk/docs/install](https://cloud.google.com/sdk/docs/install):

```sh
cd ~ && curl -fsSLO https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-darwin-arm.tar.gz
shasum -a 256 google-cloud-cli-darwin-arm.tar.gz   # compare with the SHA-256 on the install page
tar -xzf google-cloud-cli-darwin-arm.tar.gz && rm google-cloud-cli-darwin-arm.tar.gz
~/google-cloud-sdk/install.sh --quiet --install-python false \
  --path-update false --command-completion false --usage-reporting false
```

`.zshenv` and `.zshrc` already add `~/google-cloud-sdk/bin` and its completion, so the installer
must not touch the startup files. Open a new window; `gcloud info` names `python3.14`. It updates
with `gcloud components update`. Login comes in step 8.

## 7. Go tools

As on the personal Mac: [Go tools](setup-mac-personal.md#4-go-tools) (`gup import`, `gup update`,
then `govulncheck` over `~/go/bin`).

## 8. Git identity and SSH (company GitHub, SAML SSO)

Same shape as [personal step 5](setup-mac-personal.md#5-git-identity-and-signing), with the
company account and the company email:

```sh
ssh-keygen -t ed25519 -C "<company email>"
```

Give it a passphrase. Signed in to GitHub with the **company** account, Settings → SSH and GPG
keys → New SSH key: add `~/.ssh/id_ed25519.pub` twice, as an *Authentication Key* and as a
*Signing Key*. Then, next to the authentication key, **Configure SSO → Authorize** for the
company organization: until then the key authenticates but the organization's repositories
refuse it
([GitHub docs](https://docs.github.com/en/enterprise-cloud@latest/authentication/authenticating-with-saml-single-sign-on/authorizing-an-ssh-key-for-use-with-saml-single-sign-on)).

`~/.ssh/config`, above the `Match all` lines:

```
Host github.com
  IdentityFile ~/.ssh/id_ed25519       # the private key: ssh uses the agent's copy when it has one
  IdentitiesOnly yes
```

`~/.gitconfig` holds the company identity for every repository, so no `includeIf` rules. The
email is one verified on the company GitHub account (the company's policy decides between
your address and the account's no-reply address):

```ini
[user]
	name = Your Name
	email = you@company.example
	signingkey = ~/.ssh/id_ed25519.pub
[gpg]
	format = ssh
[gpg "ssh"]
	allowedSignersFile = ~/.config/git/allowed_signers
[commit]
	gpgsign = true
[tag]
	gpgsign = true
```

```sh
echo "$(git config user.email) $(<~/.ssh/id_ed25519.pub)" >| ~/.config/git/allowed_signers
ssh -T git@github.com    # "Hi <company account>! You've successfully authenticated ..."
```

The workstation checkout stays on HTTPS (step 2); only company repositories use SSH.

The CLIs, with the company accounts:

```sh
gh auth login --git-protocol ssh --web   # skip its offer to upload an SSH key: done above
install-uv                               # again, now with the attestation check
```

In the browser, authorize the organization's SSO for GitHub CLI if the page offers it; an
organization that restricts OAuth apps has to approve GitHub CLI first.
`gh repo list <org> --limit 1` shows whether it can see the organization. gcloud: your
company login plus impersonation, see [gcloud without key files](tools.md#gcloud-without-key-files).

## 9. Optional

- Claude Code: the native installer (a binary in `~/.local/bin`), then its
  [status line](shell.md#claude-code-status-line): `bash ~/.config/workstation/claude/install.sh`.

## 10. Check

```sh
zsh-doctor   # this setup, as described here
posture      # security: FileVault, firewall, keys, credentials
```

`zsh-doctor` should end with `0 warning(s)`; an `INFO` line for `nvim` not installed is
expected. `~/.zsh_history` and `~/.zsh_sessions`, left by Terminal.app before step 2, can be
deleted once the new history works. Settings `posture` labels as MDM-managed are fixed through IT.

## Updating

| What | How |
|------|-----|
| This repo | `git -C ~/.config/workstation pull`, then the [table in the README](../README.md#updating-a-machine) |
| Homebrew formulae and the font | `bubu` ([aliases](tools.md#package-manager-aliases)) |
| Go tools | `gup update` |
| uv tools | `uv tool upgrade --all`; uv itself with `install-uv` after a pin change |
| Ghostty | itself (Ghostty → Check for Updates) |
| gcloud | `gcloud components update` |

## Without Homebrew

Only if step 3 is not possible. Every tool then has its own source, and only the Go-based
ones have an updater (`gup update` scans all of `~/go/bin`).

- **Go**: the official tarball into `~/.local/go` (`.zshenv` adds `~/.local/go/bin` when it
  exists; open a new window after unpacking). Compare the SHA-256 with the one on
  <https://go.dev/dl/>. To update, remove `~/.local/go` first: unpacking over an existing tree
  leaves a broken Go ([go.dev/doc/install](https://go.dev/doc/install)).

  ```sh
  v=go1.27.4   # current release from https://go.dev/dl/
  curl -fsSLO "https://go.dev/dl/${v}.darwin-arm64.tar.gz"
  shasum -a 256 "${v}.darwin-arm64.tar.gz"
  mkdir -p ~/.local && rm -rf ~/.local/go && tar -C ~/.local -xzf "${v}.darwin-arm64.tar.gz"
  ```

- **Go-based CLIs** that Homebrew would carry:

  ```sh
  go install github.com/junegunn/fzf@latest
  go install github.com/direnv/direnv/v2@latest
  go install github.com/gokcehan/lf@latest      # lf tags (rNN) are not semver, so not in gup.json
  go install github.com/cli/cli/v2/cmd/gh@latest
  ```

- **Rust-based tools** (`starship`, `zoxide`, `eza`, `fd`, `ripgrep`, `bat`) and `shellcheck`:
  upstream release binaries for `aarch64-apple-darwin` into `~/.local/bin`, verifying each
  release's checksum. All optional; nothing updates them.
- **Nerd Font**: copy the `.ttf` files into `~/Library/Fonts`.
