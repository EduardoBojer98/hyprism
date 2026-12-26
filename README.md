<div align="center">

# Hyprism

**One Wayland desktop with a Dynamic Island, designed as a whole.**
Hyprland and a Quickshell shell for Arch, CachyOS and Fedora: one install command, one Settings app, no config files to edit.

[![Release](https://img.shields.io/github/v/release/EduardoBojer98/hyprism?color=3DD598&label=release)](https://github.com/EduardoBojer98/hyprism/releases/latest)
[![CI](https://github.com/EduardoBojer98/hyprism/actions/workflows/ci.yml/badge.svg)](https://github.com/EduardoBojer98/hyprism/actions/workflows/ci.yml)
![Hyprland 0.57](https://img.shields.io/badge/Hyprland-0.57-58E1FF?logo=hyprland&logoColor=white)
![Quickshell 0.3](https://img.shields.io/badge/Quickshell-0.3-7E57C2)
![Arch / CachyOS](https://img.shields.io/badge/Arch%20%2F%20CachyOS-supported-1793D1?logo=archlinux&logoColor=white)
![Fedora 44+](https://img.shields.io/badge/Fedora%2044%2B-supported-51A2DA?logo=fedora&logoColor=white)

[What you get](#what-you-get) · [Look](#the-look) · [Features](#features) · [Settings](#settings) · [Quick start](#quick-start) · [Keys](#keys) · [Recovery](#uninstall-and-recovery) · [Docs](docs/README.md)

<img src="docs/screenshots/features/desktop.webp" alt="Hyprism in use: the island with the time at the top, workspaces on the left, status on the right, a terminal and the file manager side by side, the dock below" width="100%">

</div>

## What you get

- **A Dynamic Island instead of a bar.** A pill on the left, the island in the middle and a pill on the right, along
  the top of the screen. The calendar, the player and the notifications grow out of the island; Weather, the Control
  Center and the system panel grow out of their pill.
- **One Settings app for everything.** 51 pages, applied live, with search, undo and a default to go back to for
  every option. No config files to edit.
- **Set up for your hardware.** The installer looks at the computer once (`./install.sh detect`) and writes what it
  found to `~/.config/hyprism/hardware.toml`. Laptop, desktop, NVIDIA, hybrid graphics, touch screen, ASUS: each gets
  what it needs, and nothing is installed for hardware you do not have.
- **Modules.** Hardware support and optional extras (dev tools, gaming, local AI, a themed login screen) switch on by
  themselves or with `--with`. See [docs/modules.md](docs/modules.md).
- **Your choices stay yours.** Settings are saved to `~/.config/quickshell/settings.json`, never in the repo, with a
  restore point at every start. [docs/settings-reference.md](docs/settings-reference.md) lists every key.
- **Free software only.** No paid apps, trials or subscriptions.
- **Arch, CachyOS and Fedora 44+.** CI installs on Arch and Fedora and tests an update from the last release.

What it is made of:

| Part | Made with |
|---|---|
| Windows, workspaces, gestures | [Hyprland](https://hypr.land) 0.57, configured in Lua, with `hypridle`, `hyprlock`, `hyprsunset` and `hyprpaper` |
| Island, dock, launcher, panels, notifications, Settings | [Quickshell](https://quickshell.org) 0.3 (QML), written for this desktop |
| Terminal and shell | Ghostty, fish, starship, fastfetch, `fzf`, `zoxide`, `ripgrep` |
| Sound, network, Bluetooth | PipeWire and WirePlumber, NetworkManager, BlueZ |
| Screenshots and recording | `grim`, `slurp`, Satty, `wf-recorder`, Tesseract (text from the screen) |
| Apps in the full setup | Nautilus, Text Editor, Loupe, Papers, Celluloid, Amberol and other GTK4 apps, KDE Connect |

Every package and why it is there: [packages/manifest.txt](packages/manifest.txt).

## The look

There is one look, **Lumen**: black and charcoal with one emerald accent, shared by the island, every panel, the dock,
the windows, the lock screen and your apps. Dark is the default; the light half is one click away.

| Dark (default) | Light |
|---|---|
| <img src="docs/screenshots/themes/lumen-dark.webp" alt="Lumen, dark, with Spotlight open"> | <img src="docs/screenshots/themes/lumen-light.webp" alt="Lumen, light, with Spotlight open"> |

Make it yours in **Settings → Appearance**:

- **Theme:** light, dark, by the wallpaper's brightness, or mixed (the desktop in one half, apps in the other); accent and
  second colour, corners, font, text size, and animations (Full, Reduced or Off). Save a look and come back to it.
- **Colours from the wallpaper:** the accents follow your own picture. Off by default.
- **Wallpaper:** the Lumen picture, your own pictures or videos, a slideshow, one per screen.
- **Icons & Cursor:** Breeze icons and the Capitaine cursor by default; pick another or add your own.
- **Window Look:** gaps, border (accent, gradient, neon, rainbow or your own colours), four title bar styles, shadow, blur.

It reaches your apps too: GTK, Qt and KDE apps, Ghostty, btop and the prompt. More in [docs/THEMES.md](docs/THEMES.md).

## Features

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/features/launcher.webp" alt="Launcher with every app in a grid and category filters"></td>
    <td width="50%"><img src="docs/screenshots/features/control-center.webp" alt="Control Center with large tiles beside tall volume and brightness sliders, round switches and the power mode"></td>
  </tr>
  <tr>
    <td><b>Spotlight</b> (tap <code>Super</code>): apps, files, settings, actions, a calculator with unit, money and time zone conversion, and web search. It opens on your most used apps and recent items, each a press of <code>Alt</code> and its number away. Three styles: Spotlight, Panel and Launchpad. Space previews a file; right-click an app to pin it, see its info or uninstall it.</td>
    <td><b>Control Center</b> (<code>Super+C</code>): up to four large tiles beside tall sliders for the volume and the brightness, round switches (Focus, Night Light, Caffeine, Phone and more) and the power mode. Settings shows the panel itself: drag its pieces where you want them.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/features/settings-home.webp" alt="Settings app, Home page: what needs attention, the state of the computer and quick switches"></td>
    <td><img src="docs/screenshots/features/mission-control.webp" alt="Mission Control with the workspaces along the top and two open windows below"></td>
  </tr>
  <tr>
    <td><b>Settings</b> (<code>Super+I</code>): opens on what needs attention, the state of things and the switches you use most. A dot marks each option you changed; click it for the default, or press <code>Ctrl+Z</code> to undo.</td>
    <td><b>Mission Control</b> (<code>Super+W</code>, three fingers up): every window at a glance, workspaces along the top. Type to find a window, drag it or press <code>Ctrl+1</code> to <code>9</code> to move it.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/features/settings-themes.webp" alt="Settings app, Theme page with a live picture of the look"></td>
    <td><img src="docs/screenshots/features/settings-bar.webp" alt="Settings app, Menu Bar page with the left pill, the island and the right pill, and items to add"></td>
  </tr>
  <tr>
    <td><b>Theme</b>: every change shows at once, on a small picture of your desktop and on the desktop itself.</td>
    <td><b>Menu Bar</b>: drag items between the left pill, the island and the right pill. Any item more than once, each copy with its own settings; ready-made layouts, and different items per screen.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/features/notifications.webp" alt="Notification centre with three notifications, one of them showing the progress of a copy"></td>
    <td><img src="docs/screenshots/features/calendar.webp" alt="Calendar with a month grid, week number and the holidays coming up"></td>
  </tr>
  <tr>
    <td><b>Notifications</b> (<code>Super+N</code>): grouped by app, with progress and buttons, and a history that survives a restart. Six designs (Tile, Capsule, Feed, Cover, Dial, Bubble), six places, time and sound per priority, Do Not Disturb on a schedule.</td>
    <td><b>Calendar</b> (click the time): public holidays for your country, observances, moon phases, week numbers and what is coming up.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/features/system.webp" alt="System panel with processor, memory, graphics, storage and the busiest apps"></td>
    <td><img src="docs/screenshots/features/lock-screen.webp" alt="Settings app, Lock Screen page with a live preview and three designs"></td>
  </tr>
  <tr>
    <td><b>System panel</b>: how the computer is doing in one line, processor, memory, graphics and storage at a glance, network, battery, fans and the busiest apps; every other reading is one click away.</td>
    <td><b>Lock screen</b>: three designs (Horizon, Tiles, Column) from modules you turn on and off, your picture, background, blur and brightness, with a live preview.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/features/power.webp" alt="Power menu with lock, sleep, hibernate, log out, restart and shut down"></td>
    <td><img src="docs/screenshots/features/menu.webp" alt="Actions in Spotlight, grouped: Phone, Focus and more"></td>
  </tr>
  <tr>
    <td><b>Power menu</b>: lock, sleep, hibernate, log out, restart, shut down, in the same three designs. Log out, Restart and Shut down ask for a second press.</td>
    <td><b>Actions</b> (Tab in Spotlight): everything the desktop can do in one list: phone, focus, capture, network, sound, updates, power. Add your own commands and put any of them on a key, a bar click, a hot corner or a Control Center tile.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/features/cheatsheet.webp" alt="Keyboard shortcut list grouped by apps, windows, workspaces, screen, keyboard and session"></td>
    <td><img src="docs/screenshots/features/welcome.webp" alt="First-run welcome with light or dark, bar layout, keyboard layouts and this computer's modules"></td>
  </tr>
  <tr>
    <td><b>Shortcut list</b> (<code>Super+/</code>): every key on screen; type to filter.</td>
    <td><b>Welcome</b>: on the first start, pick light or dark, a bar layout and your keyboard layouts, and see which modules were set up for this computer.</td>
  </tr>
</table>

<details>
<summary><b>Everything else</b></summary>

- **Bar items:** quick tools, apps button, workspaces (each with its apps' icons), active window, media, clock, date,
  weather, notifications, tray, Caps Lock and Num Lock, keyboard layout, updates, status (network, Bluetooth, sound and
  battery in one), network, Bluetooth, volume, brightness, battery, power mode, processor, memory, graphics, system info,
  floating windows, recording, power menu. Sound, network, Bluetooth, brightness, media and battery open a small panel of
  their own. More in [docs/bar.md](docs/bar.md).

  <img src="docs/screenshots/features/bar-sysinfo.webp" alt="The right pill with a system info item: processor, temperature, memory and network" width="70%">

  **System info** shows any of 27 readings (processor, temperatures, graphics, memory, drives, network, battery, fans…)
  in your order, as icons or words, with warning levels.
- **Dock:** at the bottom, left or right, on the screens you choose. Pinned apps (drag to reorder), open windows as pictures,
  icons or names, previews on hover, auto-hide, five looks, and widgets (clock, weather, media, downloads, coding agents and more).
- **Widgets:** a panel at the side of the screen (`Super+D`) or on the desktop behind your windows, with 15 widgets: weather,
  calendar, to-do, notes, timer, batteries, system, world clock and more.
- **Windows:** tiled (split, main + stack or scrolling) or floating, focus that follows the mouse, snapping, rules per app,
  a window switcher (`Alt+Tab`), hot corners, touchpad gestures, a scratchpad, workspaces made as needed or fixed per screen.
- **Displays:** arrange, scale, rotate, adaptive sync, HDR, layouts remembered per monitor, a quick switcher (`Super+P`), and
  a monitor shared with another computer over DDC/CI.
- **Screenshots:** `Print` opens a capture bar (area, window, screen, delay, record with sound), edited in Satty. Pin an area
  on top of the screen, copy text from the screen, pick a colour.
- **Focus** modes (Work, Client call, Sleep or your own), on a schedule or while an app is open; **Night Light**; **Caffeine**.
- **Phone:** link it through KDE Connect for its battery, notifications, files, clipboard and ringing it.
- **Network:** VPN from a file, DNS servers, a fixed address, a hotspot, sharing Wi-Fi with a code.
- **Clipboard history** (`Super+V`): day by day, with filters for text, links, images, files and colours, kept over restarts.
- **Typing:** the keyboard dropdown draws each layout and marks the keys that change; Caps Lock shows in the bar. An emoji
  picker (`Super+.`) and an on-screen keyboard.
- **Weather:** the sky over your place, when it turns wet or dry, the hours in one chart and ten days; several saved places, kept for offline use (Open-Meteo, no account needed).
- **Accessibility:** larger text, higher contrast, colour filters, zoom (`Super+=` and `Super+-`), less motion, and the bar,
  dock and Settings from the keyboard.
- **Small tools:** `record` (screen recording), `dropterm` (drop-down terminal), `webapp add "Name" URL` (a site as
  its own app), `remind 20m "Stand up"` (a reminder notification), `nv app` (run one app on the NVIDIA card),
  `powermode`, `monswitch` (the shared monitor), `settings-snapshot` (restore points).

</details>

## Settings

`Super+I`, or type a setting's name in Spotlight. 51 pages in 14 groups; ASUS Hardware and Touch & Tablet show only on
computers that have them. Every option with its key is in [docs/settings-reference.md](docs/settings-reference.md);
[docs/how-to.md](docs/how-to.md) shows the Settings way and the file way.

| Group | Pages |
|---|---|
| **Home** | what needs attention, the state of the network, sound, screens and battery, quick switches, what you changed lately |
| **Network** | Wi-Fi & Network, VPN & Connection, Bluetooth, Phone |
| **Appearance** | Theme, Wallpaper, Icons & Cursor, Window Look |
| **Desktop** | Menu Bar (items, layouts, per screen, system monitor), Dock, Control Center, Weather, Calendar |
| **Windows & Workspaces** | Window Behaviour, Workspaces, Mission Control, Hot Corners, App Rules |
| **Notifications & Focus** | Notifications, Focus, On-Screen Display (the volume and brightness pop-up) |
| **Displays** | Displays (resolution, scale, rotation, arrangement, adaptive sync, HDR), Night Light, Shared Monitor |
| **Sound** | volume, balance, a left/right test, output and microphone, each app's volume |
| **Keyboard & Mouse** | Keyboard, Keyboard Shortcuts, Mouse & Touchpad, Touch & Tablet |
| **Power & Lock** | Battery & Power (power mode, charge limit, history, lid), Lock & Sleep, Lock Screen, Power Menu, ASUS Hardware |
| **Apps** | Installed Apps, Default Apps, Startup Apps, Terminal |
| **Search & Tools** | Search & Launcher, Actions, Clipboard, Screenshots |
| **Privacy & Accessibility** | Privacy (what uses the microphone, camera and screen; clear histories), Accessibility |
| **System** | About (this computer, modules), Updates & Backups (channel, waiting updates, restore points), Storage, Language & Region, Date & Time, Your Account |

## Quick start

Needs Arch, CachyOS, EndeavourOS or Fedora 44+ on x86_64, and a user with `sudo`. Other Arch-based systems (Manjaro) and
other processors install with a warning: they are untested.

One command: installs git if missing, clones Hyprism to `~/hyprism` and runs the installer.

```bash
curl -fsSL https://raw.githubusercontent.com/EduardoBojer98/hyprism/main/bootstrap.sh | bash
```

Look first without changing anything (any `install.sh` option goes after `--`):

```bash
curl -fsSL https://raw.githubusercontent.com/EduardoBojer98/hyprism/main/bootstrap.sh | bash -s -- --dry-run
```

`HYPRISM_DIR=...` clones somewhere else; `HYPRISM_BRANCH=develop` takes the dev channel. Running it again updates
the clone and re-runs the install. By hand instead:

```bash
git clone https://github.com/EduardoBojer98/hyprism.git ~/hyprism && cd ~/hyprism
./install.sh --dry-run     # shows everything it would do; changes nothing
./install.sh               # does it; asks before every system change
```

After the install, `hyprism` works from any folder: it is `install.sh` with the same commands and options
(`hyprism update`, `hyprism doctor`, `hyprism --help`).

The first run asks **full or base**:

- **Full** also installs everyday apps that follow the theme (Nautilus, Text Editor, Loupe, Papers, File Roller,
  Celluloid, Amberol, Calculator, Disks, Disk Usage Analyzer, Resources, KDE Connect) and offers a themed login screen (greetd +
  ReGreet, asked before it replaces yours).
- **Base** sets up only the desktop and keeps your own apps and login screen.

Change it later with `./install.sh --profile full` or `--profile base`; nothing is uninstalled either way.

Then log out and pick **Hyprland** at the login screen (starting it without one: [docs/install.md](docs/install.md)).

| Command | What it does |
|---|---|
| `./install.sh doctor` | checks this computer against the repo, with the fix for each problem; changes nothing |
| `./install.sh update` | pulls Hyprism, updates the system, runs new migrations, relinks, restarts the shell |
| `./install.sh detect` | looks at the hardware again |
| `./install.sh modules` | lists the modules and which are on; `--with NAME` / `--without NAME` override |
| `./install.sh channel [stable\|dev]` | shows the update channel, or switches to it and updates (stable = `main`, dev = `develop`) |
| `./install.sh rollback` | goes back to the version before the last update |
| `./install.sh backups` | lists the files it moved aside |
| `./install.sh uninstall` | removes the links, puts backups back, undoes the system changes |

All commands and flags: `./install.sh --help`. Each also runs as `hyprism <command>` once installed.

### Modules

| Switches on by itself when found | Only when you ask (`--with NAME`) |
|---|---|
| `laptop`, `nvidia`, `nvidia-hybrid`, `asus`, `tablet`, `ddc-monitor`, `logitech`, `quirk-flow-x13`, `claude-desktop` | `greeter` (themed login screen), `hibernate`, `dev` (mise, Docker), `gaming` (Steam, GameMode, MangoHud), `ai` (Ollama) |

## Keys

`Super` = Windows key. All of these can be changed in **Settings → Keyboard & Mouse → Keyboard Shortcuts**; **`Super+/` shows
every one on screen**. They are defined in `config/hypr/.config/hypr/modules/binds.lua`.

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
| `Alt+Shift+S` | Screenshot: drag an area or click a window (editor) |
| `Ctrl+Print` | Screenshot an area, copy only |
| `Shift+Print` | Screenshot this screen |
| `Super+Print` | Screenshot a window (click it) |
| `Ctrl+Shift+Print` | Screenshot both screens |
| `Alt+Print` | Screenshot in 5 seconds |
| `Super+Ctrl+S` | Pin an area of the screen on top |
| `Super+Shift+T` | Copy text from the screen |
| `Super+Alt+R` | Record the screen (again: stop) |
| `Super+Alt+Shift+R` | Record an area (again: stop) |
| `Super+Shift+C` | Colour picker |
| `Super+P` | Display switcher: extend, mirror, one screen, presets |
| `Super+=` / `Super+-` | Zoom in at the pointer / out |
| `Super+M` | Hand the shared monitor over and back (only when a shared monitor is set up) |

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
| Brightness keys | Brightness (where the hardware exists) |
| Keyboard backlight keys | Keyboard backlight (where the hardware exists) |
| Lid closed / opened | Fixed: lock and sleep handling |

Three fingers sideways switch workspace; three fingers up open Mission Control.

## Where to go next

- [Install](docs/install.md): the full steps for Arch and Fedora, update, remove, virtual machines.
- [User guide](docs/USER-GUIDE.md): the desktop, Settings and recovery.
- [How do I change...](docs/how-to.md): look, bar, keys, screens, power, with the Settings way and the file way.
- [The look](docs/THEMES.md), [the bar](docs/bar.md), [hardware](docs/hardware.md), [modules](docs/modules.md),
  [every setting](docs/settings-reference.md).
- [Troubleshooting](docs/troubleshooting.md): when something does not work.
- All docs: [docs/README.md](docs/README.md). To contribute: [CONTRIBUTING.md](CONTRIBUTING.md).

## Customise

The top level of this repo:

| Path | What |
|---|---|
| `install.sh` | the one command (install, update, doctor, detect, modules, rollback, backups, uninstall) |
| `bootstrap.sh` | the one-line install: installs git, clones or updates the repo, runs `install.sh` |
| `config/` | one folder per app, mirroring `~`: `hypr`, `quickshell`, `ghostty`, `fish`, `scripts` (`~/.local/bin`), `themes`, … |
| `distros/` | `arch.sh`, `fedora.sh`: package install, repos, NVIDIA driver ([distros/README.md](distros/README.md)) |
| `docs/` | the documentation ([docs/README.md](docs/README.md)) |
| `lib/` | the installer's parts, one file each |
| `migrations/` | one-time changes that carry an old install to a newer layout ([migrations/README.md](migrations/README.md)) |
| `modules/` | hardware support and optional extras; copy `modules/_template/` to add one |
| `packages/` | `manifest.txt` (what and why), `arch.txt` and `fedora.txt` (real names) |
| `plugins/` | the Hyprland title-bar minimise plugin, built by `hypr-plugins` |
| `tests/` | the checks (`tests/lint.sh`, `tests/all.sh`); `tests/nested.sh` runs a test desktop in a window |
| `themes` | a shortcut link to `config/themes/.local/share/hyprism/themes`, where Lumen lives |

- **Your own config, left alone by updates:** `~/.config/hypr/user.lua` and `~/.config/ghostty/user.conf` load last.
- **A new module:** [docs/modules.md](docs/modules.md). **A new bar item:** [docs/bar.md](docs/bar.md).
- **Another distro:** `distros/<id>.sh` and `packages/<id>.txt`.
- Fonts the themes use that distros do not ship are in `config/fonts/` (SIL Open Font License).

## Uninstall and recovery

| What broke | Do this |
|---|---|
| Dotfiles | `./install.sh uninstall` removes the links and puts back backed-up files (`./install.sh backups` lists them) |
| The Hyprland session | Ctrl+Alt+F3 for a text console, then `desktop-reset` or `./install.sh uninstall` |
| The shell (bar, dock) | `qs kill` (restarts by itself); `qs log` shows errors; `desktop-reset shell` |
| A Settings choice | `desktop-reset` (puts your settings aside, nothing is deleted), a restore point (Settings → System → Updates & Backups), or the dot after an option |
| An update | `./install.sh rollback` |

More: [docs/troubleshooting.md](docs/troubleshooting.md).

## Secrets

Never in this repo: SSH/GPG keys, API keys, tokens, `.env` files. `.gitignore` blocks the common names and a
gitleaks pre-commit hook scans every commit. Settings files never land in the repo folder.

## License

[MIT](LICENSE).
