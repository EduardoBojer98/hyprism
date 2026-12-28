<div align="center">

# Hyprism

**A Hyprland desktop with a Dynamic Island, for Arch, CachyOS and Fedora.**
One command installs it. One Settings app changes everything.

[![CI](https://github.com/EduardoBojer98/hyprism/actions/workflows/ci.yml/badge.svg)](https://github.com/EduardoBojer98/hyprism/actions/workflows/ci.yml)
![Hyprland 0.57](https://img.shields.io/badge/Hyprland-0.57-58E1FF?logo=hyprland&logoColor=white)
![Quickshell 0.3](https://img.shields.io/badge/Quickshell-0.3-7E57C2)
![Arch / CachyOS](https://img.shields.io/badge/Arch%20%2F%20CachyOS-supported-1793D1?logo=archlinux&logoColor=white)
![Fedora 44+](https://img.shields.io/badge/Fedora%2044%2B-supported-51A2DA?logo=fedora&logoColor=white)

[Install](#install) · [Features](#features) · [Settings](#settings) · [Keys](#keys) · [Recovery](#recovery) · [Docs](docs/README.md)

<img src="docs/screenshots/demo.webp" alt="A short tour: Spotlight, the Control Center, the calendar, a coding agent, the weather, widgets, Settings and Mission Control" width="100%">

<sub>[The same tour as a video](docs/screenshots/demo.mp4)</sub>

</div>

The time sits in an island at the top of the screen, with a pill of items on each side. The calendar, the player and the
notifications open out of the island, the other panels out of the pills.

- Settings has 52 pages. Changes apply at once, and you can undo them.
- The installer looks at your hardware and sets up only what the computer has.
- Your settings stay in your home folder, with a restore point at every start.
- All of it is free software.

## The look

One look, Lumen: black and charcoal with an emerald accent, in a dark and a light half. GTK, Qt and KDE apps, the terminal,
btop and the prompt follow it. The pictures here have a lime accent, the Archivo font and a bar arranged in Settings.

| Dark (default) | Light |
|---|---|
| <img src="docs/screenshots/themes/lumen-dark.webp" alt="Lumen, dark, with Spotlight open"> | <img src="docs/screenshots/themes/lumen-light.webp" alt="Lumen, light, with Spotlight open"> |

You can change the accent, corners, fonts, gaps, window borders, title bars, icons and cursor, or take the colours from your
wallpaper. Wallpapers can be pictures, videos or a slideshow, one per screen. More in [docs/THEMES.md](docs/THEMES.md).

## Features

<img src="docs/screenshots/features/desktop.webp" alt="Hyprism in use: the island with the time at the top, workspaces on the left, status on the right, a terminal and the file manager side by side, the dock below" width="100%">

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/control-center.webp" alt="Control Center in the Tiles layout: screens, volume, Wi-Fi, Bluetooth, Caffeine and the power mode"></td>
    <td width="50%"><img src="docs/screenshots/features/widgets.webp" alt="Widgets: weather, calendar, music, notes and to-do"></td>
  </tr>
  <tr>
    <td><b>Control Center</b> (<code>Super+C</code>): blocks you drag, resize and add like on a phone. Four layouts: Orbs, Tiles, Rows and Shelf.</td>
    <td><b>Widgets</b> (<code>Super+D</code>): 21 of them on a grid, in a side panel or on the desktop. Each has a pencil for its size and settings.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/launcher.webp" alt="Launcher with every app in a grid and category filters"></td>
    <td width="50%"><img src="docs/screenshots/features/menu.webp" alt="Actions in Spotlight, grouped: Phone, Focus and more"></td>
  </tr>
  <tr>
    <td><b>Spotlight</b> (tap <code>Super</code>): apps, files, settings, web search, and sums with units, money and time zones. Three styles.</td>
    <td><b>Actions</b> (Tab in Spotlight): everything the desktop can do, plus your own commands. Put any of them on a key, a bar click or a hot corner.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/settings-home.webp" alt="Settings, Home page: what needs attention, the state of the computer and quick switches"></td>
    <td width="50%"><img src="docs/screenshots/features/settings-bar.webp" alt="Settings, Menu Bar page with the left pill, the island and the right pill"></td>
  </tr>
  <tr>
    <td><b>Settings</b> (<code>Super+I</code>): opens on what needs attention. A dot marks what you changed; click it for the default, or press <code>Ctrl+Z</code>.</td>
    <td><b>Menu Bar</b>: 30 items to drag into place. Use one twice with different settings, or give each screen its own bar.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/settings-themes.webp" alt="Settings, Theme page with a live picture of the look"></td>
    <td width="50%"><img src="docs/screenshots/features/settings-widgets.webp" alt="Settings, Widgets page with the panel to arrange and the widgets to add"></td>
  </tr>
  <tr>
    <td><b>Theme</b>: light or dark, accent, corners, fonts and motion, shown on the desktop as you change them.</td>
    <td><b>Widget editor</b>: drag to move, drag a corner to resize, and add from a list you can search.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/notifications.webp" alt="Notification centre with three notifications, one showing the progress of a copy"></td>
    <td width="50%"><img src="docs/screenshots/features/calendar.webp" alt="Calendar with a month grid, own events and the holidays coming up"></td>
  </tr>
  <tr>
    <td><b>Notifications</b> (<code>Super+N</code>): grouped by app, with replies, progress and history. Six designs, and Do Not Disturb on a schedule.</td>
    <td><b>Calendar</b> (click the time): your own events from Google, Nextcloud or any iCal address, with public holidays and moon phases.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/weather.webp" alt="Weather panel with the sky over a city, the next hours and ten days"></td>
    <td width="50%"><img src="docs/screenshots/features/system.webp" alt="System panel with processor, memory, graphics, storage and the busiest apps"></td>
  </tr>
  <tr>
    <td><b>Weather</b>: the sky over your place, when it turns wet or dry, the hours and ten days.</td>
    <td><b>System panel</b>: how the computer is doing in one line, then processor, memory, graphics, storage and the busiest apps.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/mission-control.webp" alt="Mission Control with the workspaces along the top and two open windows below"></td>
    <td width="50%"><img src="docs/screenshots/features/clipboard.webp" alt="Clipboard history with a search field, filters by kind and three entries"></td>
  </tr>
  <tr>
    <td><b>Mission Control</b> (<code>Super+W</code>, three fingers up): every window at once. Type to find one, drag it to move it.</td>
    <td><b>Clipboard</b> (<code>Super+V</code>): everything you copied, day by day, with search and pins.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/capture.webp" alt="Capture panel with area, window, screen, recording, delay and sound"></td>
    <td width="50%"><img src="docs/screenshots/features/lock-screen.webp" alt="Settings, Lock Screen page with a live preview and three designs"></td>
  </tr>
  <tr>
    <td><b>Capture</b> (<code>Print</code>): an area, a window or a screen, with a delay, or a recording with sound.</td>
    <td><b>Lock screen</b>: three designs built from parts you turn on and off.</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/power.webp" alt="Power menu with lock, sleep, hibernate, log out, restart and shut down"></td>
    <td width="50%"><img src="docs/screenshots/features/cheatsheet.webp" alt="Keyboard shortcut list grouped by apps, windows, workspaces, screen, keyboard and session"></td>
  </tr>
  <tr>
    <td><b>Power menu</b>: three designs. Log out, Restart and Shut down ask for a second press.</td>
    <td><b>Shortcut list</b> (<code>Super+/</code>): every key on screen; type to filter.</td>
  </tr>
</table>

<details>
<summary><b>Everything else</b></summary>

- **Bar:** media, tray, keyboard layout, updates, coding agents, recording and more. System info shows any of 27 readings, with
  warning levels. See [docs/bar.md](docs/bar.md).
- **Dock:** at the bottom, left or right, with window previews, auto-hide and its own widgets.
- **Windows:** tiled or floating, snapping, rules per app, `Alt+Tab`, hot corners, touchpad gestures and a scratchpad.
- **Displays:** arrange, scale and rotate; adaptive sync, HDR, presets, and layouts remembered per monitor. A monitor can be
  shared with another computer.
- **More capture:** an editor, pinned screenshots, text from the screen and a colour picker.
- **Focus modes** by hand, on a schedule or while an app is open. **Night Light**. **Caffeine**, from 30 minutes to always.
- **Coding agents:** see which Claude Code or Codex session is working or waits for you, and answer Claude Code from the bar.
- **Phone:** battery, notifications, files, clipboard and ringing it, through KDE Connect.
- **Network:** Wi-Fi with a code to share it, VPN files, DNS, a fixed address, a hotspot.
- **Typing:** an emoji picker, an on-screen keyboard, and keyboard layouts drawn key by key.
- **Backups:** Settings warns when your files have no backup or an old one.
- **Accessibility:** larger text, contrast, colour filters, zoom, less motion, and full keyboard use.
- **Language:** English, with Serbian started. A language is [one file](docs/CONVENTIONS.md#how-to-add-things).
- **In the terminal:** `record`, `dropterm`, `webapp add "Name" URL`, `remind 20m "Stand up"`, `nv app` (use the NVIDIA card),
  `powermode`, `screenshot`, `monswitch`, `settings-snapshot`, `calendar-events`, `backup-status`.

</details>

Built with [Hyprland](https://hypr.land) 0.57 (Lua config) and [Quickshell](https://quickshell.org) 0.3 (QML), plus Ghostty, fish,
starship, PipeWire and NetworkManager. [packages/manifest.txt](packages/manifest.txt) lists every package and why it is there.

## Install

You need Arch, CachyOS, EndeavourOS or Fedora 44+ on x86_64, and a user with `sudo`.

```bash
curl -fsSL https://raw.githubusercontent.com/EduardoBojer98/hyprism/main/bootstrap.sh | bash
```

It clones Hyprism to `~/hyprism` and asks before every system change. To see what it would do first:

```bash
curl -fsSL https://raw.githubusercontent.com/EduardoBojer98/hyprism/main/bootstrap.sh | bash -s -- --dry-run
```

The first run asks **full** (the desktop, everyday apps and a themed login screen) or **base** (only the desktop). Then log out
and pick **Hyprland** at the login screen. Full steps: [docs/install.md](docs/install.md).

Afterwards these also run from any folder as `hyprism update`, `hyprism doctor` and so on:

| Command | What it does |
|---|---|
| `./install.sh update` | updates Hyprism and the system |
| `./install.sh doctor` | finds problems and prints the fix; changes nothing |
| `./install.sh rollback` | goes back to the version before the last update |
| `./install.sh channel [stable\|dev]` | shows or switches the update channel |
| `./install.sh modules` | lists the modules; `--with NAME` / `--without NAME` turn one on or off |
| `./install.sh detect` | looks at the hardware again |
| `./install.sh backups` | lists the files it moved aside |
| `./install.sh uninstall` | removes Hyprism's links and puts your files back |

### Modules

| On when the hardware or app is there | On when you ask (`--with NAME`) |
|---|---|
| `laptop`, `nvidia`, `nvidia-hybrid`, `asus`, `tablet`, `ddc-monitor`, `logitech`, `quirk-flow-x13`, `claude-desktop` | `greeter` (login screen; part of the full setup), `hibernate`, `dev` (mise, Docker), `gaming` (Steam, GameMode, MangoHud), `ai` (Ollama) |

What each one changes: [docs/modules.md](docs/modules.md).

## Settings

`Super+I`, or type a setting's name in Spotlight. Every option with its key: [docs/settings-reference.md](docs/settings-reference.md).

| Group | Pages |
|---|---|
| **Home** | what needs attention, quick switches, what you changed last |
| **Network** | Wi-Fi & Network, VPN & Connection, Bluetooth, Phone |
| **Appearance** | Theme, Fonts, Wallpaper, Icons & Cursor, Window Look |
| **Desktop** | Menu Bar, Dock, Widgets, Control Center, Weather, Calendar |
| **Windows & Workspaces** | Window Behaviour, Workspaces, Mission Control, Hot Corners, App Rules |
| **Notifications & Focus** | Notifications, Focus, On-Screen Display |
| **Displays** | Displays, Night Light, Shared Monitor |
| **Sound** | output, microphone, each app's volume |
| **Keyboard & Mouse** | Keyboard, Keyboard Shortcuts, Mouse & Touchpad, Touch & Tablet |
| **Power & Lock** | Battery & Power, Lock & Sleep, Lock Screen, Power Menu, ASUS Hardware |
| **Apps** | Installed Apps, Default Apps, Startup Apps, Terminal |
| **Search & Tools** | Search & Launcher, Actions, Clipboard, Screenshots |
| **Privacy & Accessibility** | Privacy, Accessibility |
| **System** | About, Updates & Backups, Storage, Language & Region, Date & Time, Your Account |

ASUS Hardware and Touch & Tablet show only on computers that have them.

## Keys

`Super` is the Windows key. `Super+/` shows this list on screen, and Settings → Keyboard Shortcuts changes any of them.

**Apps**

| Keys | Action |
|---|---|
| tap `Super` | Spotlight |
| `Super+Return` | Terminal |
| `` Super+` `` | Drop-down terminal |
| `Super+Space` | Spotlight |
| `Super+E` | File manager |
| `Super+I` | Settings |
| `Super+B` | Web browser |
| `Super+V` | Clipboard history |
| `Super+.` | Emoji picker |
| `Super+Shift+Space` | Spotlight: files |
| `Super+A` | All applications |
| `Super+C` | Control Center |
| `Super+N` | Notification centre |
| `Super+D` | Widgets |
| `Super+Alt+A` | Go to the coding agent that waits for you |
| `Super+Shift+N` | Do Not Disturb on / off |
| `Super+/` | Keyboard shortcuts (this list) |
| `Ctrl+Shift+Esc` | Task manager |

**Keyboard**

| Keys | Action |
|---|---|
| `Super+Ctrl+Space` | Next keyboard layout |

**Windows**

| Keys | Action |
|---|---|
| `Super+W` | Mission Control |
| `Alt+Tab` / `Alt+Shift+Tab` | Switch windows, forwards / backwards (hold `Alt`) |
| `Super+Q` | Close window |
| `Super+F` / `F11` | Fullscreen |
| `Super+Shift+F` | Maximise |
| `Super+T` | Float / tile |
| `Super+J` | Swap split direction |
| `Super+H` | Minimise (restore from the dock) |
| `Super+Z` | Window menu: snap, move, opacity |
| `Super+Arrows` | Focus left, right, up, down |
| `Super+Shift+Arrows` | Move window |
| `Super+left-drag` / `Super+right-drag` | Drag / resize window |

**Workspaces**

| Keys | Action |
|---|---|
| `Super+1` to `Super+0` | Go to workspace 1 to 10 |
| `Super+Shift+1` to `Super+Shift+0` | Send window to workspace 1 to 10 |
| `Super+Tab` | Previous workspace |
| `Super+Ctrl+Down` | Next empty workspace |
| `Super+mouse wheel` | Next / previous workspace |
| `Super+S` | Show / hide scratchpad |
| `Super+Alt+S` | Send window to scratchpad |

**Screen**

| Keys | Action |
|---|---|
| `Print` | Capture bar: area, window, screen, delay, record |
| `Super+Shift+S` / `Alt+Shift+S` | Screenshot: drag an area or click a window, then edit it |
| `Ctrl+Print` | Screenshot an area, copy only |
| `Shift+Print` | Screenshot this screen |
| `Super+Print` | Screenshot a window (click it) |
| `Ctrl+Shift+Print` | Screenshot all screens |
| `Alt+Print` | Screenshot in 5 seconds |
| `Super+Ctrl+S` | Pin an area of the screen on top |
| `Super+Shift+T` | Copy text from the screen |
| `Super+Alt+R` | Record the screen (again: stop) |
| `Super+Alt+Shift+R` | Record an area (again: stop) |
| `Super+Shift+C` | Colour picker |
| `Super+P` | Display switcher: extend, mirror, one screen, presets |
| `Super+=` / `Super+-` | Zoom in at the pointer / out |
| `Super+M` | Hand a shared monitor over and back (once one is set up) |

**Hardware, desktop, session, media**

| Keys | Action |
|---|---|
| `Super+F5` | Next power mode (where the computer has power modes) |
| `Super+F6` | Move the keyboard to the bar (arrows, Enter, Esc) |
| `Super+Shift+F6` | Move the keyboard to the dock (arrows, Enter, menu key, Esc) |
| `Super+L` | Lock the screen |
| `Super+Shift+R` | Reload Hyprland |
| `Super+Shift+E` | Log out |
| Volume, mute, microphone mute, play / pause, next, previous keys | Media |
| Brightness and keyboard backlight keys | Brightness (where the computer has them) |

Three fingers sideways switch workspace; three fingers up open Mission Control.

## Recovery

| What broke | Do this |
|---|---|
| A setting | the dot after it, `Ctrl+Z`, or a restore point in Settings → Updates & Backups |
| The bar or dock | `shell-stop` (it starts again by itself); `qs log` shows errors |
| Everything in Settings | `desktop-reset` moves your settings aside and starts on the defaults |
| An update | `./install.sh rollback` |
| The whole session | `Ctrl+Alt+F3` for a text console, then `desktop-reset` or `./install.sh uninstall` |

More: [docs/troubleshooting.md](docs/troubleshooting.md).

## Make it your own

`~/.config/hypr/user.lua` and `~/.config/ghostty/user.conf` load last, and updates leave them alone.

| Path | What is in it |
|---|---|
| `install.sh`, `bootstrap.sh`, `lib/` | the installer |
| `config/` | one folder per app, laid out like your home folder |
| `modules/` | hardware support and extras |
| `packages/`, `distros/` | package names and how each distro installs them |
| `migrations/` | one-time changes for older installs |
| `plugins/` | the minimise button for Hyprland's title bars |
| `tests/` | the checks; `tests/nested.sh` opens a test desktop in a window |
| `docs/` | [guides and references](docs/README.md) |

To contribute, read [CONTRIBUTING.md](CONTRIBUTING.md). Secrets never go in this repo, and a gitleaks hook scans every commit.

## License

[MIT](LICENSE). The fonts in `config/fonts/` are under the SIL Open Font License.
