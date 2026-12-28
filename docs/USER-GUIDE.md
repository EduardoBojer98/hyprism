# User guide

How to use the desktop once it is [installed](install.md). To change one thing, see [how-to.md](how-to.md).

## First login

Pick **Hyprland** at the login screen. A **Welcome** panel asks for light or dark, a bar layout and your keyboard layouts.
Its action in Spotlight opens it again.

Three keys to know: tap `Super` to search, `Super+I` for Settings, `Super+/` for every shortcut. The full list is in the
[README](../README.md#keys).

## The bar and the dock

The time is in the island at the top centre. A pill on each side holds the other items. Click an item to open its panel;
right-click empty space on the bar for quick actions. [bar.md](bar.md) has the rest.

The dock shows pinned and open apps. Drag to reorder, right-click for an app's windows and actions.

Volume, network, Bluetooth, brightness, media and battery open a small panel with only that control. Every panel closes with
Escape or a click outside it.

## Spotlight

Tap `Super` or press `Super+Space`. It finds apps, files, settings and actions, and searches the web. `Alt` with a number opens a
suggestion. Settings → Search & Launcher has three styles: Spotlight, Panel (with details beside the results) and
Launchpad (every app on the whole screen).

- **Actions:** press Tab. Everything the desktop can do is here: capture, network, sound, focus, power, updates. Make your own in
  Settings → Actions (a command, an app, a snippet, a link, or several in a row) and put it on a key, a bar click or a hot corner.
- **Quick Look:** move to a file with the arrows and press Space for a preview. From a file manager, run
  `qs ipc call quicklook open %f`.
- **Converters:** `5 km in mi`, `70 f to c`, `100 eur to ron`, `3pm tokyo`, `days until 25 dec`. Enter copies the answer. Money
  uses the European Central Bank's daily rates.
- **Launchpad:** hold an icon, then drag it. Drop it on another app to make a folder. Click a folder's name to rename it.

## Control Center

`Super+C`. Click a block's icon to switch it, or its arrow for the list behind it. Click a slider's icon to mute; its arrow has
the devices and each app's volume.

The pencil edits it: drag to move, drag a corner to resize, "-" to remove. Settings → Control Center has four layouts, each with
its own arrangement, and more blocks: apps, actions and Settings pages.

## Widgets

`Super+D`. The pencil or a right-click edits them: drag to move, drag a corner to resize, and use a widget's pencil for its own
settings. Settings → Widgets does the same with more room and has ready-made panels.

Settings → Widgets → Place keeps them on the desktop behind your windows, on one screen or all of them. Rain and snow in the
Weather widget fall when it appears and under the pointer.

## Notifications and focus

- `Super+N` opens the history, `Super+Shift+N` is Do Not Disturb. Dismissed ones stay under **Earlier** for 7 days.
- Settings → Notifications has six designs, and the place, size, time and sound.
- A **focus mode** (Settings → Focus) can silence all but chosen apps, change the wallpaper, open apps, and turn on Night Light or
  Caffeine. It runs by hand, on a schedule or while an app is open, and puts everything back when it ends.
- **Caffeine** keeps the screen on for 30 minutes, 1 hour, 2 hours or always. A cup shows in the bar while it is on.

## Calendar and weather

Click the time for the calendar. Settings → Calendar adds your own events: paste the iCal address of a Google calendar (its
"Secret address in iCal format") or a Nextcloud one ("Copy subscription link"), or the path of an `.ics` file. It only reads them, every
half hour. Anyone with the address can read that calendar, so it is kept in a private file and left out of exported settings.

Weather comes from Open-Meteo and needs no account. Add your places in Settings → Weather; the first is the default. Without a
network you see the last forecast, marked as old.

## Windows and workspaces

`Super+Q` closes, `Super+T` floats or tiles, `Super+F` is fullscreen, `Super+H` minimises to the dock. `Super+Arrows` moves the
focus, with `Shift` it moves the window. `Super+1` to `0` goes to a workspace, with `Shift` it sends the window there. Hold `Super`
and drag to move a window, or right-drag to resize it.

- **Snap:** drag a floating window to the left or right edge to tile it there, or to the top to maximise it. `Super+Z` has halves,
  thirds and quarters.
- **`Alt+Tab`:** hold Alt, press Tab to move on, let go to switch.
- **Workspaces per screen:** Settings → Workspaces picks the one each screen starts on, and can keep fixed ones on a screen. Unplug the
  screen and they work like any other; plug it back in and your choice returns.
- **Mission Control** (`Super+W`, three fingers up): type to find a window, drag it onto a workspace, or press `Ctrl+1` to `9`.
- **All windows floating:** Settings → Window Behaviour, or the Control Center's Floating block.
- **Borders, title bars, gaps and shadow:** Settings → Window Look.

## Screenshots and recording

`Super+Shift+S` or `Alt+Shift+S` freezes the screen. Drag an area, click a window, or press Enter for the whole screen, then
draw on it. Enter copies and saves, `Ctrl+S` saves, Escape cancels.

`Print` opens the capture bar, with a delay and recording. `Super+Ctrl+S` pins an area on top of the screen: scroll to zoom,
double-click to close. `Super+Shift+T` copies text from the screen. Files go to `~/Pictures/Screenshots/`; Settings → Screenshots
changes that.

In a terminal: `screenshot area|screen|window|all|delay N|pin`, with `--edit`, `--copy` or `--save`, and `record`.

## Clipboard

`Super+V`. Type to search, left and right pick a kind (text, links, images, files, colours), Space shows the whole entry. Pins stay
on top. The history survives a restart; Settings → Clipboard sets how much is kept and what is never saved.

## System panel

Click a processor, memory, graphics or system info item. The first line says how the computer is doing. **More details** has every
thread, disk and graphics card. **Needs a look** shows only when a service failed or Hyprland's config has an error.

## Settings

`Super+I`. Search finds pages and single options, also inside the popups of widgets and bar items. The page list is in the
[README](../README.md#settings).

A dot after an option means you changed it; click it for the default. `Ctrl+Z` undoes the last change. `Alt+Left` and `Alt+Right`
go back and forward. Changes apply at once, except the apps' language (next login) and what the lid and power button do (set by
the `laptop` module).

**Language & Region → Language of the desktop** changes Hyprism's own words. Serbian is started; what isn't translated stays in
English.

## Your files

Settings are saved in one file, `~/.config/quickshell/settings.json`, never in git. The shell writes the files other programs read
from it, so change Settings and not these:

| File written from `settings.json` | For | Settings page |
|---|---|---|
| `~/.config/hypr/settings/hypridle.conf` | hypridle: dim, lock, screens off, sleep | Lock & Sleep |
| `~/.config/hypr/settings/input.lua` | Hyprland: keyboard layouts, repeat, touchpad, pointer | Keyboard & Mouse |
| `~/.config/hypr/settings/displays.lua` | Hyprland: screen arrangement, modes, scale, rotation | Displays |
| `~/.config/monswitch.conf` (`.off` while off) | `monswitch`: a monitor shared with another computer | Shared Monitor |
| `~/.config/hypr/settings/keybinds.lua`, `windows.lua` | Hyprland: your shortcut changes, window behaviour | Keyboard Shortcuts, Window Behaviour |
| `~/.config/hypr/settings/theme.lua`, `hyprlock-theme.conf` | Hyprland and the lock screen: the theme | Theme |
| `~/.config/hypr/settings/language.lua` | apps' language and formats (next login) | Language & Region |
| `~/.config/ghostty/theme.conf`, `~/.config/fuzzel/theme.ini`, `gtk-3.0/` + `gtk-4.0/hyprism.css` | terminal, emoji picker and GTK apps: the theme's colours | Theme |
| `~/.config/hypr/settings/wallpaper` (a link; for a video, to its still frame in `~/.cache/hyprism/live`), `shared.lua` (while a shared monitor is away) | hyprpaper and hyprlock (a video plays in mpvpaper over it); monitors.lua | Wallpaper; Shared Monitor |

Kept elsewhere: startup apps in `~/.config/autostart/`, icon and cursor themes in `~/.local/share/icons/`, your calendars in
`~/.config/hyprism/calendars.json`, notes, to-dos and habits in `~/.local/share/hyprism/widgets.json`.

Deleting one of these resets that part. `./install.sh` puts back the ones Hyprland needs.

### Backups

Restore points and snapshots are on the same disk as your files, so they don't replace a backup. Settings → Updates & Backups shows
which backup program you have and when it last finished. Settings → Home warns when there is none or the last one is more than two
weeks old. It knows Pika Backup, Déjà Dup, Vorta, Borg, restic and Back In Time; for Kopia and Duplicity it can't tell when.

## Screens

Plug a screen in and it works. Settings → Displays arranges, scales and rotates; each monitor is remembered, on any port.

- **Presets** save a layout and can apply it when exactly those screens are connected.
- **Main screen** is where notifications and the volume pop-up show.
- `Super+P` switches between extend, mirror, one screen and your presets.
- **Advanced** has adaptive sync, HDR and the highest refresh rate for new screens.

In a terminal: `qs ipc call displays list`, `displays preset <name>`, `displays mode extend|mirror|only:<screen>`.

### A monitor shared with another computer

This needs the `ddc-monitor` module and DDC/CI switched on in the monitor's own menu. Pick the monitor and its two inputs in
Settings → Shared Monitor. `Super+M` then hands it over and back, and your windows move off it while it is away. **Also switch** adds
up to three more monitors.

## Keyboard and screen readers

`Super+F6` moves the keyboard to the bar and `Super+Shift+F6` to the dock. Tab moves between controls, Space or Enter presses, arrows
change a slider or a choice. Controls have names for screen readers, but this has not been tested with Orca.

## Hardware

The installer writes what it finds to `~/.config/hyprism/hardware.toml`. `./install.sh detect` looks again. If a value is wrong, add
the right one under `[override]` at the end. `./install.sh modules` lists the optional parts. More in [hardware.md](hardware.md) and
[modules.md](modules.md).

## Network, Bluetooth and phone

- **Wi-Fi & Network:** click a network for its addresses, joining automatically, forgetting it, and a code to share it.
- **VPN & Connection:** add a VPN from its `.ovpn` or WireGuard `.conf` file; DNS, a fixed address, a hotspot and data used. The full
  editor, for hidden networks, is at the end.
- **Bluetooth:** Search looks for 30 seconds. To pair from the other device, turn on **Visible to other devices**.
- **Phone:** install KDE Connect on the phone, join the same Wi-Fi and press **Pair**. Accept only if both show the same key. You get
  its battery, notifications and clipboard, and you can send files, ring it and control media.

Phone not found with a firewall on? KDE Connect needs ports 1714 to 1764, TCP and UDP:

```bash
sudo ufw allow 1714:1764/udp && sudo ufw allow 1714:1764/tcp
```

```bash
sudo firewall-cmd --permanent --add-service=kdeconnect && sudo firewall-cmd --reload
```

## Your own config

The files linked into `~/.config` belong to the repo. If you edit one, updates stop until you commit or undo it. Use these
instead; they load last and updates leave them alone:

| For | Your file | What goes in it |
|---|---|---|
| Hyprland | `~/.config/hypr/user.lua` | Lua, like the files in `~/.config/hypr/modules/`: binds, rules, settings. A mistake shows in `hyprctl configerrors`. |
| Ghostty | `~/.config/ghostty/user.conf` | Ghostty settings, e.g. `font-size = 13`, or `command = bash` for another shell than fish. |
| Fish | any new file in `~/.config/fish/conf.d/` | aliases, functions, variables; `~/.config/fish/config.fish` is yours too. |
| Starship | a copy of `~/.config/starship.toml` under another name | point fish at it: `set -gx STARSHIP_CONFIG ~/.config/my-starship.toml` in a `conf.d` file. |

`./install.sh doctor` lists any other file you added to a folder Hyprism manages.

## Recovery

You never need to reinstall for a broken setting. More in [troubleshooting.md](troubleshooting.md).

| What | Do |
|---|---|
| The desktop looks wrong | `desktop-reset` in a terminal (`Super+Return`). Your settings move to `~/.local/state/hyprism/reset-<time>/`; copy a file back to undo. `desktop-reset shell` resets only the bar, dock, theme and panels. |
| A change in Settings went wrong | Settings → Updates & Backups → Restore points (the newest 10 are kept), or `settings-snapshot list` and `settings-snapshot restore ID`. |
| `settings.json` is damaged | The shell keeps it as `settings.json.broken` and starts on the defaults. |
| Hyprland shows a red bar | `hyprctl configerrors` names the file and line. |
| The bar or dock is missing or frozen | `shell-stop`; it starts again within 3 seconds. Then `qs log`. |
| Notifications stopped | Another program took over, for example `mako`: `pkill mako`. |
| A shortcut does nothing | See what it is set to in Settings → Keyboard Shortcuts. |
| No working screen | `Ctrl+Alt+F3`, log in, `desktop-reset`, then `Ctrl+Alt+F1` or reboot. |
| Check everything | `./install.sh doctor` |
| Remove Hyprism | `./install.sh uninstall` |
