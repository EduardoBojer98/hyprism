# How do I change...

Each entry gives the Settings way (`Super+I`, then page → row) and the file or command way. The file is
`~/.config/quickshell/settings.json`; the shell reloads it when you save it. A key you leave out keeps its default
(defaults: `config/quickshell/.config/quickshell/ConfigData.qml`). A bad value is ignored and the shell logs why
(see [troubleshooting.md](troubleshooting.md)).

A one-line way to set a key from a terminal: `qs ipc call config set SECTION KEY 'JSON'`, for example
`qs ipc call config set bar hiddenOn '["DP-1"]'`.

## Look

**Light or dark.** Settings → Theme → Light or dark, or the Control Center. File: `appearance.mode` =
`"theme"` (its own default, dark), `"light"` or `"dark"`.

**The accent colour.** Settings → Theme → Colours → Accent. File:
`appearance.custom.lumen.accent` = `"#ff9e7a"`. Without a second colour of your own, the second follows it.
See [THEMES.md](THEMES.md).

**The wallpaper.** Settings → Wallpaper (folders, slideshow, blur). File: `wallpaper.folders`
(list of folders), `wallpaper.current` (one picture), `wallpaper.slideshow`, `wallpaper.interval` (minutes).
`appearance.wallpaper` = `false` keeps your wallpaper instead of the theme's own.

**Font and text size.** Settings → Fonts. It is used by the desktop, GTK, Qt and Flatpak apps and everything else that asks for no
font by name. Add your own there (.ttf, .otf, .ttc, a .zip or a folder), or with `fonts add FILE`. File:
`appearance.custom.lumen.font`, `appearance.custom.lumen.size` (px), and `appearance.fontScale` (1 = normal).

**The workspace a screen starts on.** Settings → Workspaces → Your screens. It counts while that screen is connected, with
dynamic and fixed workspaces. File: `workspaces.starts` = `{ "SCREEN": 2 }`, the screen by its description or port.

**The cursor.** Settings → Icons & Cursor (theme, size, add a theme). File: `appearance.cursorTheme`,
`appearance.cursorSize`.

**How Spotlight looks.** Settings → Search & Launcher → Style (a picture of each). File: `launcher.style` =
`"spotlight"` (the default: one compact search bar that grows into results), `"panel"` (wider, with a detail
pane beside the results) or `"launchpad"` (a big sheet of every app over a dark screen). It opens in the middle of the screen
the pointer is on. What it shows before you type:
`launcher.startView`, suggestions (`"home"`) by default; apps per row: `launcher.columns`. From a
terminal: `qs ipc call config set launcher style '"panel"'`.

## The bar and the dock

**Which items are in the bar.** Settings → Menu Bar → Items (drag between the left pill, the island and the right pill). File:
`bar.layout` = `{ "start": [...], "center": [...], "end": [...] }`. Item ids: the folder names in `config/quickshell/.config/quickshell/bar/items/`.

**One item's icon, label, click, warn level.** Settings → Menu Bar, click the item. File: `bar.items.<id>`:

```json
"bar": { "items": { "weather": { "icon": "", "format": "{value} outside", "click": "panel:calendar", "warn": 30 } } }
```

All keys: [bar.md](bar.md).

**The system-info readings.** Same page, item `sysinfo`. File: `bar.items.sysinfo.metrics`, for example
`["cpu", "cpu_temp", "ram"]`; also `mode`, `interval`, `onlyAbove`, `thresholds` (levels per reading, set on the same page). The list of readings:
[the sysinfo README](../config/quickshell/.config/quickshell/bar/items/sysinfo/README.md).

**A different bar on my second screen.** Settings → Menu Bar → Screens. File: `bar.monitors` =
`{ "DP-1": { "start": [...], "center": [...], "end": [...] } }` (see [bar.md](bar.md)).

**Hide the bar on one screen.** Settings → Menu Bar → Screens. File: `bar.hiddenOn` = `["DP-1"]`. Screen names:
`hyprctl monitors`.

**The dock on or off, pinned apps.** Settings → Dock (Show the dock, Pinned apps). File: `dock.enabled`,
`dock.pinned` (desktop entry ids), `dock.hiddenOn` (screens without a dock), `dock.autoHide`. Its place:
`bar.layout.dock` = `"bottom"`, `"left"` or `"right"`.

**Dock size and open windows.** Settings → Dock → Size: Small, Medium, Large, Huge, or drag the slider for any size
between (`dock.iconSize`, 24 to 72 px). Open windows as names (`dock.nameOnly`) shows each open window as its app's
name only, without an icon, picture or title, in the dock and in the bar.

**Dock widgets.** Settings → Dock → Widgets. File: `dock.widgets`, ids in order: `clock`, `date`,
`weather`, `media`, `volume`, `battery`, `load`, `network`, `screenshot`, `trash` (right-click twice to empty),
`downloads`, `missionControl`, `claude` (the coding agents), `widgets` (opens the widget panel). Each reads only while it
is on the dock. A new one: a file `dock/<id>.qml` (a `DockBody`) and a row in `Theme.dockWidgets`.

**Widget panel.** `Super+D` opens it; Settings → Widgets. File: `widgets.items`, in order, as `"id:size"` with the size in
cells, such as `"weather:4x2"` (four columns; each widget's sizes are in `Widgets.all`); `widgets.side` = `"right"` or `"left"`; `widgets.place` = `"panel"` (slides in when called) or `"desktop"`
(always there behind the windows, called to the front the same ways), `widgets.screen` for which screen then (`"all"`: every one), `widgets.apps` the
Apps widget's desktop ids, `widgets.photos` the Photos folder. Notes, to-dos, habits, countdowns and the timer are kept in `~/.local/share/hyprism/widgets.json`. A new one: a file `widgets/<id>.qml` (a `WidgetBody`)
that
looks at its `cols` and `rows`, and a row in `Widgets.all`.

## Keys, input, screens

**A keyboard shortcut (rebind, disable).** Settings → Keyboard & Mouse → Keyboard Shortcuts: click a shortcut's keys and
press new ones. File: `keybinds.overrides.<id>` = `{ "keys": "SUPER + K" }`; `"keys": ""` turns it off. The `<id>`
is the first word of each `add(...)` line in `config/hypr/.config/hypr/modules/binds.lua`. Mouse and hardware-switch
binds are fixed.

**A keyboard layout and the switch key.** Settings → Keyboard & Mouse → Keyboard → Keyboard layouts, Switch layouts
with. File: `input.layouts` = `[{ "code": "us", "variant": "" }, { "code": "de", "variant": "" }]` (up to 4),
`input.shortcut` = 0 Alt+Shift, 1 Ctrl+Shift, 2 Caps Lock, 3 none. `Super+Ctrl+Space` always works.

**The keyboard in the pictures (Settings → Keyboard, Shortcuts).** Settings → Keyboard & Mouse → Keyboard → Your keyboard:
which one, its size and its keys (ANSI, ISO, JIS, ABNT). File: `input.boards`. Models known by their USB id are listed in
`config/scripts/.local/lib/hyprism/keyboards.tsv` (from QMK, the Linux kernel and Framework); `python3
tests/keyboards-table.py` downloads the lists again.

**Touchpad options.** Settings → Keyboard & Mouse → Mouse & Touchpad → Touchpad. File: `input.naturalScroll`,
`input.tapToClick`, `input.disableWhileTyping`, `input.clickMethod` (`"clickfinger"` or `"buttonareas"`),
`input.scrollFactor`, `input.middleEmulation`, `input.dragLock`, `input.sensitivity`.

**Screen arrangement, scale, refresh rate, adaptive sync.** Settings → Displays. File: `displays.layout.<screen>` =
`{ "mode": "2560x1440@144", "position": "0x0", "scale": 1, "transform": 0 }`; `displays.vrr` = `"off"`, `"on"`
or `"fullscreen"`; `displays.preferHighRefresh`.

**Lock and sleep times.** Settings → Lock & Sleep. File: `idle.lockMin`, `idle.sleepMin` (on battery), `idle.sleepOnPowerMin` (plugged in; a desktop uses only this one) (minutes, 0 = never).

**Caffeine.** Settings → Lock & Sleep → Keep awake for: 30 min, 1 h, 2 h or Always. File: `caffeine.defaultMinutes` (0 =
always). Command: `qs ipc call caffeine start MINUTES`, `stop` or `toggle`.

**Your own calendar.** Settings → Calendar → Your calendars. Command: `calendar-events add NAME`, with the address on its input;
`calendar-events list` and `remove ID`. Kept in `~/.config/hyprism/calendars.json`, not in `settings.json`.

**The desktop's language.** Settings → Language & Region → Language of the desktop. File: `language.shell` = `""` (English) or
`"sr@latin"`.

**Default apps.** A fresh install sets a file manager, browser, text editor, image and PDF viewer only where none is set (`./install.sh --only defaults`). Settings → Apps → Default Apps (browser, files, PDF, text, images, task manager). Command:
`xdg-settings set default-web-browser firefox.desktop`; `xdg-mime default org.gnome.Nautilus.desktop inode/directory`.
The **terminal** the `Super+Enter` key opens is the terminal in Settings → Default Apps, or `apps.terminal` in the file (for example `"ghostty +new-window"`).

**Startup apps.** Settings → Apps → Startup Apps. Command: `startup-apps add org.gnome.Nautilus` (a desktop entry id),
`startup-apps list`, `startup-apps remove FILE`. They live in `~/.config/autostart/`, not in `settings.json`.

**Notifications and Do Not Disturb.** Settings → Notifications. Key `Super+Shift+N`. File:
`notifications.dnd`, `notifications.timeoutSec`, `notifications.mutedApps`.

**Night light.** Settings → Night Light. File: `nightLight.mode` = `"off"`, `"on"`, `"sun"` or
`"schedule"`; `nightLight.temperature` (K), `nightLight.from`, `nightLight.to`.

**The on-screen display.** Settings → On-Screen Display. File: `osd.volume`,
`osd.brightness`, `osd.micMute`, `osd.layout`, `osd.capsLock`, `osd.modes`, `osd.style` (`"bar"`, `"tile"`, `"fill"`, `"column"`),
`osd.position` (`"bottom"`, `"top"`, `"left"`, `"right"`, `"center"`), `osd.size`, `osd.screen`, `osd.timeoutMs`.

## Power and hardware

**Power mode.** Settings → Battery & Power → Power mode, or the Control Center. Key `Super+F5`. Command:
`powermode quiet|balanced|performance`.

**Battery charge limit.** Only where the `asus` module is on: Settings → Battery & Power → Charge limit (60,
80 or 100 %). Command: `asusctl battery limit 80`. Other laptops: no row (the code gives none).

**Share a monitor with another computer.** Needs the `ddc-monitor` module. Settings → Shared Monitor,
which lists the inputs the monitor reports. Without the Settings app: `monswitch setup` asks the same questions in a terminal.
File: `monitorShare.enabled`, `monitorShare.output`, `monitorShare.thisInput`, `monitorShare.otherInput`. Key `Super+M`
hands it over.

**Run an app on the second graphics card.** `nv APP`, for example `nv blender`. For a Steam game, put
`nv %command%` in its launch options.

**Turn a hardware module on or off.** `./install.sh --with NAME` or `--without NAME`, then `./install.sh`.

**Correct a wrong hardware guess.** Add a line under `[override]` at the end of `~/.config/hyprism/hardware.toml`,
for example `display.internal = "eDP-2"` or `module.tablet = false`. Detection never changes that part.

## Starting over

**Reset one page or everything.** One page: its **Reset to defaults** button. Everything Settings wrote:

```bash
desktop-reset
```

Only the shell (theme, bar, dock, panels): `desktop-reset shell`. Your files are moved to
`~/.local/state/hyprism/reset-<time>/`, not deleted; copy one back to undo.
