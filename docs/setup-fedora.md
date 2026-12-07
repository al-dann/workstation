# Fedora — standalone

As the [guest](setup-orbstack-guest.md), except: clone the repo and run `install.sh` from
the clone (as on the Mac); Ghostty's terminfo comes with Ghostty; keys and `~/.gitconfig` live
on this machine, as in the Mac's [step 5](setup-mac-personal.md#5-git-identity-and-signing); HTTPS credentials via
`git-credential-libsecret` with a desktop session. Plus a Nerd Font (pinned release, checksum verified):

```sh
tmp=$(mktemp -d)
curl -fsSL -o "$tmp/JetBrainsMono.tar.xz" \
  https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/JetBrainsMono.tar.xz
echo "04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf  $tmp/JetBrainsMono.tar.xz" | sha256sum -c -
mkdir -p ~/.local/share/fonts/JetBrainsMono
tar -C ~/.local/share/fonts/JetBrainsMono -xJf "$tmp/JetBrainsMono.tar.xz" && fc-cache -f
rm -rf "$tmp"
```
