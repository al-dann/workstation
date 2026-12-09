# Git and SSH

## What `install.sh` sets up

`install.sh` is idempotent and never overwrites or edits an existing file. It:
- links `~/.config/zsh` (when the repo lives elsewhere), `~/.config/git/config` and `~/.config/git/ignore`;
- creates `~/.zshenv` (the bootstrap below), an empty `~/.gitconfig` and `~/.ssh/config`
  (with the SSH baseline include) only if they don't exist;
- prints an `ACTION` line, and exits 1, for anything already in the way: an existing file at a
  link location, `~/.zshenv` without `ZDOTDIR`, a set `core.excludesFile`, or an existing
  `~/.ssh/config` without the baseline include, or an existing `~/.zprofile`, `~/.zshrc`,
  `~/.zlogin` or `~/.zlogout`. Once `ZDOTDIR` is set, zsh no longer reads those from your home
  directory, so their contents (a PATH line, for example) must move into `local.zshenv` or
  `local.zsh`.

The rest of this section describes what it sets up, for doing it by hand or merging.

**Bootstrap** — `~/.zshenv` (works everywhere, no admin needed):

```sh
cat > ~/.zshenv <<'EOF'
export ZDOTDIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"
[[ -r $ZDOTDIR/.zshenv ]] && source "$ZDOTDIR/.zshenv"
EOF
```

zsh reads `~/.zshenv` before `ZDOTDIR` is known, which is why it sources the repo's `.zshenv`
itself; `.zprofile` and `.zshrc` are then read from `ZDOTDIR` automatically. Installers that
follow `ZDOTDIR` (Homebrew's *Next steps*, for one) therefore write into this repo's
`.zprofile`; `git -C ~/.config/workstation status` should stay clean.

**Global git baseline** — [`git/ignore`](../git/ignore) (files no repo should ever commit:
OS metadata, editor swap files, per-user AI agent settings, direnv cache, `.local/` scratch,
local env overrides, Terraform state/plans) and [`git/config`](../git/config) (defaults:
`pull.ff=only`, `fetch.prune`, `transfer.fsckObjects`, `merge.conflictStyle=zdiff3`, rerere,
`rebase.autoSquash/updateRefs`, histogram diffs, ...).

```sh
git config --global --get core.excludesFile   # must print nothing, or git skips git/ignore
touch ~/.gitconfig                            # must exist, or `git config --global` writes into the repo
mkdir -p ~/.config/git
ln -s ~/.config/zsh/git/ignore ~/.config/git/ignore
ln -s ~/.config/zsh/git/config ~/.config/git/config
```

Git reads `~/.config/git/config` first and `~/.gitconfig` second, so `~/.gitconfig` overrides
the baseline and holds what differs per machine: `user.name`/`user.email` (personal vs
company), commit signing, credential helpers, `url.*.insteadOf`. A pre-commit hook rejects
those keys in `git/config`. Check where a value comes from with
`git config --show-origin --get <key>`.

A separate company identity for everything under `~/work/`, in `~/.gitconfig`:

```ini
[includeIf "gitdir:~/work/"]            # trailing / = everything below; repos only, not the dir itself
	path = ~/.config/git/work.inc          # [user] email / signingkey for the company
```

Reached through a symlink (an OrbStack guest's `~/src` pointing at a Mac directory), a
repo matches only the pattern of its real location: write `gitdir:/Users/<you>/...` rather
than `gitdir:~/...` when guests share the rule. A repo's own `.git/config` beats both: a
`user.email` set there wins over the rule, on purpose or not.
`git config --show-origin user.email` inside the repo shows which one applies.

Credentials: prefer SSH remotes. For HTTPS, macOS uses the keychain (`osxkeychain`, Apple git's
default); on Fedora with a desktop session use `git-credential-libsecret`; in the OrbStack guest
(no keyring) use `gh auth setup-git`, and check `gh auth status` for where the token is stored.

Both files are a personal safety net: teammates and CI don't see them, so each repo still
needs its own `.gitignore` for project files.

**SSH client baseline** — [`ssh/baseline.conf`](../ssh/baseline.conf): `AddKeysToAgent`,
`ForwardAgent no`, `ForwardX11 no`, `HashKnownHosts`, keep-alives, macOS keychain passphrases.
Include it at the **end** of `~/.ssh/config`; ssh takes the first value it finds, so host blocks
above it override the defaults:

```
Host github.com
  IdentityFile ~/.ssh/id_ed25519       # ssh uses the agent's copy when it has one, else reads this file
  IdentitiesOnly yes

Match all
  Include ~/.config/zsh/ssh/baseline.conf
```

`~/.config/workstation/ssh/baseline.conf` works as well on a machine with that checkout
(`install.sh` and `zsh-doctor` accept either); an OrbStack guest has only `~/.config/zsh`.

Name the **private** key where it is on disk: ssh asks the agent first and otherwise reads
the file, takes the passphrase from the keychain and adds the key to the agent
(`AddKeysToAgent`). A `.pub` path works only while the agent already holds the key, as in an
OrbStack guest; with an empty agent ssh has no key to offer.

`IdentitiesOnly` and connection sharing (`ControlMaster`) are per host on purpose: a global
`IdentitiesOnly` offers no keys where they exist only in an agent (the OrbStack guest uses the Mac's
forwarded agent), and a shared master socket lets any process running as you reuse an
authenticated connection.
