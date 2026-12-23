# Module: claude-desktop

Claude Desktop stays signed in: a small start script makes it use the keyring, which it doesn't find on Hyprland.

- **On when:** `/usr/bin/claude-desktop` exists and `~/.local/bin/claude-desktop` is missing or already this script. A
  different file there is yours and is left alone (turning the module on with `--with` moves it to a backup).
- **Adds:** `~/.local/bin/claude-desktop`, which starts the app with `--password-store=gnome-libsecret`. That is the
  Secret Service, so it works with KWallet and GNOME Keyring.
- **Turn on or off yourself:** `./install.sh --with claude-desktop` / `--without claude-desktop`.
- **Check:** after a full quit and start, `~/.config/Claude/logs/main.log` has no new `backend=basic_text` line.
