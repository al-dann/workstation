# Shell

## Plugins

No third-party plugin manager. `plugins.zsh` fetches each plugin at a **pinned commit SHA** into
`$ZDOTDIR/plugins/`; changing a SHA re-fetches on the next shell start.

| Plugin | Purpose |
|--------|---------|
| [zsh-vi-mode](https://github.com/jeffreytse/zsh-vi-mode) | Vi keybindings |
| [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) | Fish-style inline suggestions |
| [fast-syntax-highlighting](https://github.com/zdharma-continuum/fast-syntax-highlighting) | Syntax highlighting |
| [zsh-history-substring-search](https://github.com/zsh-users/zsh-history-substring-search) | Up/down arrow history filtering |

Upgrading is review-then-pin:

```sh
zplugin-outdated                        # newest upstream tag per plugin (tools-outdated adds the 7-day rule)
zplugin-diff zsh-vi-mode v0.13.0        # log + diffstat; prints the SHA to pin
```

## Keybindings

| Key | Action |
|-----|--------|
| `Ctrl+R` | Fuzzy history search (fzf) |
| `Ctrl+T` | Fuzzy file search including hidden files (fzf + fd) |
| `Alt+C` | Fuzzy `cd` (fzf + fd) |
| `Ctrl+F` | Fuzzy file search excluding hidden files |
| `Ctrl+→` / `Ctrl+←` | Move forward / backward one word |
| `↑` / `↓`, `k` / `j` (vi normal mode) | History search by substring |
| `Ctrl+\` | Toggle autosuggestions |

`Alt+C` on macOS: with a non-US keyboard layout (British, for one) Ghostty sends *Option*+C as
`ç`, so the binding never fires. `macos-option-as-alt = true` fixes that but also stops
*Option*+3 typing `#`; instead make only *Option*+C act as *Alt*, in the Ghostty config:

```
keybind = alt+c=esc:c
```

## History

- Stored in `~/.local/state/zsh/history` (mode 600) with timestamps; `history` shows them.
- A command starting with a space is not recorded.
- Lines containing `token`, `secret`, `passw`, `api_key`, `bearer`, `authorization:` stay in the
  session's memory but are not written to the file.

## Starship config

[`starship.toml`](../starship.toml), loaded via `STARSHIP_CONFIG` in `.zshenv`. Requires a
[Nerd Font](https://www.nerdfonts.com) in the terminal. Without starship a minimal prompt is used.

## OrbStack machines in Ghostty

On the Mac, in Ghostty, `orb` (default machine) and `orb -m <machine>` switch the current
split to the machine's colour theme and restore Ghostty's configured colours when the guest
shell exits, also on Ctrl+C, keeping the exit status ([`os/darwin.zsh`](../os/darwin.zsh)).
The same goes for `orb run`/`exec`/`shell` and the `-u`, `-w`, `-s` and `-p` flags. Only opening
a shell is themed: `orb list`, `orb -m <machine> <command>` and any form it does not recognise
run untouched. Outside Ghostty (Terminal.app, VS Code, tmux) `orb` is not wrapped.

Map machines to themes in `local.zsh`:

```zsh
ORB_GHOSTTY_THEMES=( dev 'Monokai Pro' work 'TokyoNight' scratch '' )   # '' = no theme
ORB_GHOSTTY_THEME_DEFAULT='Ubuntu'   # machines not listed (the default); '' = off
```

- Names as `ghostty +list-themes` prints them, or an absolute path to a theme file. Looked up
  where Ghostty looks: `~/.config/ghostty/themes/`, then the app's bundled themes. A name that
  stops resolving (bundled themes come from iTerm2-Color-Schemes and can be renamed) prints
  `orb: Ghostty theme not found: <name>` and runs `orb` unthemed.
- Applied: palette, foreground, background, cursor colour. Ghostty implements no escape
  sequence for selection colours, so those stay the host's.
- Not covered: `ssh <machine>@orb`, IDE remotes, or anything else that does not go through `orb`.

**`orb` on PATH.** OrbStack's shell integration puts `source ~/.orbstack/shell/init.zsh` in
`~/.zprofile`, which zsh no longer reads once `ZDOTDIR` is set (`install.sh` flags the file).
`.zshenv` does what that file does (appends `~/.orbstack/bin` to PATH and its completions to
`fpath`), so the line can be dropped.

## Claude Code status line

Install Claude Code with the native installer (a standalone binary in `~/.local/bin`, no Node.js);
`claude doctor` shows the install method. An old npm install can be removed once the native one works.

Claude Code sources this zsh config once per session and replays its aliases and options in the
shell its Bash tool uses. Human-only behaviour (`ls`/`cat` replacements, the `-` alias, `NO_CLOBBER`,
`RM_STAR_WAIT`) is skipped when `CLAUDECODE` is set. Check what Claude's shell actually gets by asking
Claude Code to run `alias; setopt`: `ls` should not be `eza`, and `noclobber` should not be listed.


A two-line status bar for [Claude Code](https://claude.com/claude-code) sessions lives in
[`claude/`](../claude/). Wire it into `~/.claude/settings.json` (idempotent, merges only `statusLine`):

```sh
bash ~/.config/workstation/claude/install.sh   # requires jq
```

See [`claude/README.md`](../claude/README.md).
