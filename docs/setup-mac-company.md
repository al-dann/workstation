# macOS — company laptop (no admin)

Not yet rewritten as a step-by-step sequence like the [New Mac](setup-mac-personal.md) one; the
order is the same (config, then packages, then Go tools, then identity). Where Homebrew is
missing, the Go CLIs it would carry (`fzf`, `direnv`, `lf`) come from `go install` instead.

Nothing below needs `sudo`. Check your company's software policy first: endpoint protection
may block or report unsigned binaries.

- **Company proxy / TLS interception**: export the proxy and CA variables in the current
  window *before* anything downloads (clone, Homebrew, Go), then put them in
  `local.zshenv` (from `local.zshenv.example`) right after the clone and before
  `install.sh`, so every new shell and the plugin download use them. Both local files are
  loaded only if owned by you and not group/world-writable (`chmod 600`).
- **Homebrew** — use it if the company provides it (Self Service / pre-installed); then follow
  the personal list. A user-local Homebrew in `~/homebrew` is detected too, but it is
  unsupported upstream and builds most formulae from source.
- **Go** — official tarball into `~/.local/go` (`.zshenv` adds `~/.local/go/bin` when it
  exists, so open a new window after unpacking). Compare the SHA-256 with the one listed on
  <https://go.dev/dl/>. To update, remove `~/.local/go` first: unpacking over an existing
  tree leaves a broken Go ([go.dev/doc/install](https://go.dev/doc/install)).

  ```sh
  v=go1.27.4   # current release from https://go.dev/dl/
  curl -fsSLO "https://go.dev/dl/${v}.darwin-arm64.tar.gz"
  shasum -a 256 "${v}.darwin-arm64.tar.gz"
  mkdir -p ~/.local && rm -rf ~/.local/go && tar -C ~/.local -xzf "${v}.darwin-arm64.tar.gz"
  ```

- **Go-based tools** — [`gup import`](setup-mac-personal.md#4-go-tools), plus:

  ```sh
  go install github.com/junegunn/fzf@latest
  go install github.com/direnv/direnv/v2@latest
  go install github.com/gokcehan/lf@latest      # lf tags (rNN) are not semver, so not in gup.json
  ```

- **Python** — `install-uv`, then as on the Mac: nothing needs admin rights. Behind a
  TLS-intercepting proxy, see the uv lines in `local.zshenv.example` first.
- **Rust-based tools** (`starship`, `zoxide`, `eza`, `fd`, `ripgrep`, `bat`) — upstream release
  binaries for `aarch64-apple-darwin` into `~/.local/bin`, verifying each release's checksum.
  All of them are optional.
- **Nerd Font** — copy the `.ttf` files into `~/Library/Fonts` (per-user, no admin).
- **Shell** — zsh is already the default login shell on macOS; nothing to change.
