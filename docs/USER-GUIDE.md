# User guide

How to live on the desktop after [installing it](install.md). To change one thing, see [how-to.md](how-to.md).

## First login and the welcome

Log in and pick **Hyprland**. The first time, a **Welcome** panel offers a theme, light or dark, a bar layout and
your keyboard layouts, and lists the keys to know. It opens once; the "Welcome" action in the menu shows it again.

The three keys to know: **tap `Super`** to search for anything, **`Super+I`** for Settings, **`Super+/`** for
every shortcut. The full key list is in the [README](../README.md#keys).

## The desktop

- **The bar** holds items (workspaces, clock, tray, battery and more). One engine draws it for every theme, on any
  screen edge. See [bar.md](bar.md).
- **Right-click empty menu bar space** for quick things (Mission Control, a screenshot, Do Not Disturb, …) and
  its settings. Add your own there: Settings > Actions, place "Menu bar right-click".
- **The dock** shows pinned and open apps, at the bottom, left or right edge. Right-click an app for its windows
  and actions (new window, minimise, pin, quit). Drag an app to move it: pinned apps keep their order; open apps
  start in workspace order and keep yours until you log out.
- **The launcher and the menu.** `Super+Space` opens Spotlight. Before you type it lists your apps and recent items: `Alt+1`
  to `Alt+8` open them by number. The **Actions** tab (click it, or press Tab) is the
  menu: with nothing typed it lists everything under headings; type to find one.
  - **Phone** and **Focus**: the linked phone, and each Focus mode.
  - **Appearance**: its settings, Light mode, Dark mode, Default light/dark, and a "Bar layout: name" for each bar preset.
  - **Screens & capture**: screenshots, record the screen or an area, stop recording, text from the screen, colour
    picker, Mission Control, Night Light, Displays, the shared monitor (only when set up).
  - **Network & sound**: Wi-Fi and Bluetooth (only where the computer has them), Sound output and input.
  - **System**: Clipboard history, Keyboard shortcuts, Do Not Disturb, Caffeine, Welcome, Update the system and
    Hyprism, Check this computer (doctor), ROG Control Center (ASUS only). Update and doctor open a terminal that
    stays open at the end.
  - **Power**: Lock, Sleep, Hibernate (where it works), Log out, Restart, Shut down, Power menu. The menu has three
    designs (Settings → Power → Power Menu); Log out, Restart and Shut down ask for a second press
    there, and ask first in the launcher; Lock runs at once.
  - **Your actions**: buttons and toggles you make in Settings → Actions (a command, an app, a snippet to paste, a
    folder or link to open, a chain of actions). Show them in Spotlight, on a bar click or a hot corner, or give one
    a key in Keyboard Shortcuts → Your shortcuts. A failing action shows a notification; every run is logged in
    `~/.local/state/hyprism/actions.log`. While you type a command, a program that isn't installed (or a typo,
    with the closest name) shows under the field; Save then asks once more ("Save anyway").
- **Shortcuts from apps**: apps that ask for global shortcuts through the desktop portal (OBS, Discord, …) show
  in Settings → Keyboard Shortcuts → From apps once they have run. Give one keys there and it works while the app
  is in the background; a saved one stays listed ("not running now") when the app is closed.
- **Control Center** (`Super+C`): a grid of blocks for Wi-Fi, Bluetooth, the volume, the brightness, media, the power mode
  and more. Click an icon to switch it; a name with an arrow opens its list. Drag a slider, click its icon to mute, or its
  arrow for the devices and each app's volume. The pencil edits it: drag blocks to move them, the corner to resize, "-" to
  take one off. Settings > Control Center has four layouts (Orbs, Tiles, Rows, Shelf), each with its own arrangement, and
  adds apps, actions and Settings pages as blocks. `qs ipc call controlcenter edit` opens it ready to edit.
- **Notifications** have their own panel from the bell (`Super+N`): Do Not Disturb (`Super+Shift+N`), history by app.
  Click one to open the app that sent it; its own buttons (and a reply field, for chat apps that offer one) are on
  the card. Settings → Notifications picks one of six designs (Tile, Capsule, Feed, Cover,
  Dial, Bubble), shows samples of them on your screen, moves the popups (click a spot
  on the preview) and sizes them. With the pointer on a popup, all of them stay.
  New ones you haven't seen yet (timed out, or held by Do Not Disturb) have a dot. Dismissed ones move to
  **Earlier** at the bottom of the panel, kept for 7 days (Settings → Notifications → Keep dismissed ones) with
  Clear history; a click there opens the app. Earlier stays folded until you click Show history.
- **Focus modes** (Settings > Focus, the Control Center's Focus tile, launcher actions such as *Focus: Work*):
  Work, Client call and Sleep to start, and any you add. Each can turn on Do Not Disturb while letting chosen apps
  through, set a wallpaper, open apps, and turn on Night Light or Caffeine; turning it off puts those back. A mode can
  run on a schedule (days and times, past midnight too); turned off by hand, it stays off until its next window. The
  bell shows the mode's icon and name. From a key: `qs ipc call focus set <name>`, `off`, `toggle`, `status`, `list`.
- **On-screen display**: a small pop-up that confirms volume, brightness, microphone, layout and caps lock changes.

Websites as apps are made in a terminal with `webapp add "Name" https://address`; there is no menu entry yet.

## Windows and workspaces

Keys: `Super+Q` close, `Super+F` fullscreen, `Super+T` float or tile (floated again, a window comes back where it was), `Super+H` minimise (restore from the dock),
`Super+Arrows` move focus, `Super+Shift+Arrows` move the window, `Super+1` to `0` go to a workspace,
`Super+Shift+1` to `0` send the window there, `Super+W` Mission Control, `Super+drag` and `Super+right-drag` move
and resize. A three-finger swipe sideways switches workspace. The full list: `Super+/`.

`Super+D` brings up your widgets at the side of the screen; Escape or a click beside them closes. "Edit widgets" under them,
or a right-click on one, lets you add, remove, resize (drag a corner) and rearrange; Settings → Widgets does the same with more
room. Settings → Widgets → Place keeps them on the desktop behind your windows instead.

`Alt+Tab` shows the open windows, most recently used first: hold Alt and press Tab again (Shift+Tab goes back),
let go of Alt to switch. One Alt+Tab goes back to the window before. Escape or a click outside cancels.

Mission Control (`Super+W`, a three-finger swipe up) lays out this workspace's windows, with every screen's
workspaces along the top, grouped under each screen's name. Click a workspace to go there, or "New workspace" to
start one; drag a window onto either to move it, or press `Ctrl+1`–`Ctrl+9` for the picked one. Type to find a window,
arrows pick one, `Enter` goes to it, `Delete` closes it. Settings > Mission Control: which screens, what a click does
("See its windows" first), the New tile, and the picture size.

### Screenshots

`Alt+Shift+S`: the screen freezes (menus and tooltips stay); drag an area, click a window, or click the empty desktop
(or press **Enter**) for the whole screen. The size shows in real pixels; Esc or a right click cancels. Then annotate (arrow, shapes,
pen, highlighter, text, numbered markers, blur, crop). **Enter** copies and saves, **Ctrl+S** saves, **Esc** cancels.
`Print` opens the capture bar: Area / Window / Screen, a delay, Record (area or screen) and the sound to record
(none, desktop, microphone). After a capture the picture is annotated, copied, or saved and copied, as set in
`capture.after`; folders, delay and sound are `capture.*` in settings.json. Files land in `~/Pictures/Screenshots/`.
In a terminal: `screenshot area|screen|window|all|delay N`; add `--edit`, `--copy` (clipboard only) or `--save`.

`Super+Ctrl+S` (or `screenshot pin`): drag an area and it stays on top of the screen. Drag it to move, scroll to zoom,
middle or double click to close, right click to copy. Up to 12 pins; the menu has "Remove all pinned screenshots".

Settings → Screenshots: what happens after a capture, the folder, the delay, the notification, and the recording's
sound and folder. The picker is the shell's own (`ScreenPicker.qml`); grim takes the picture and Satty
edits it. Without the shell running, `screenshot` in a terminal picks with slurp. Flameshot is not used: its single overlay window
misbehaves with mixed scaling such as 1.2 next to 1.0 (see `docs/history/audit/v3/research.md`).

### Panels, menus and flyouts

- Every panel closes on Escape and on a click outside it. It opens on the monitor of the item you clicked.
- A panel taller than the room scrolls inside its frame, with a fade at the cut edge.
- Menus follow Up, Down, Home, End and Enter.
- Volume, network, Bluetooth, brightness, media and battery / power items open a small flyout with just that
  control. The status item opens the flyout of the icon you click. Battery shows charge, draw in watts, time left,
  CPU temperature, fans, the power mode (Silent / Balanced / Performance) and Caffeine.
- `F6` moves the keyboard to the bar, `Shift+F6` to the dock.
- **Clipboard** (`Super+V`): pins first, then day by day; type to search, ←→ for one kind (text, links, images, files,
  colours), Space for the whole entry. The history is on disk (`~/.local/share/clipboard`) and survives a restart, and the
  last copy is ready to paste when you log in. Settings → Clipboard shows what is kept and sets how much, for how long and
  what is never saved.
- The notification history and Earlier are kept in `~/.local/state/hyprism/notifications.json` and survive a restart.

### Weather

Settings → Weather: search a place, add it, rename, reorder or remove it. The first place is the default. The panel
opens on the sky over the place: the sun or the moon stands where it really is between rising and setting (the times are
under its path; the moon has its real phase), and rain and snow fall while it is open. Under it one sentence says when
it turns wet or dry, a chart holds all the hours (point at one for its temperature, sky and chance of rain), and the days
stand side by side. With several places there is a button for each. Press "Updated" to fetch again. The last answer is cached, so with no network the panel shows it marked as old. Data comes
from Open-Meteo; no key needed.

### System panel

Click the CPU, memory, GPU or system info item (or open the System panel). The first line says how the computer is
doing ("Everything is fine", "Memory is nearly full"). Under it, without scrolling: processor, memory, graphics and
storage with a word or what is free, the network, battery and fans, and the apps that are busiest right now (all
processes of an app together).

More details has the rest: each processor thread, speed and load, swap and the largest apps, each graphics card (a
sleeping one shows "Asleep" and is never woken to look), every disk, reads and writes, and the network graph.

"Needs a look" shows only when something is wrong: a failed service (yours or the system's) or errors in the
Hyprland config. Details opens a terminal with the failed services, the config errors and the latest crashes.

### Window frame and launcher

Settings → Window Look → Border: Accent, Gradient, Neon (the accent with a glow), Mono, Rainbow, Sunset, Ocean or
your own two or three colours, each shown as a small preview. A frame of several colours runs at the angle you set, and
turns only when you switch "Turn the colours" on, with animations on Full, the power mode not Silent, and on AC unless
you allow it on battery. Its width is there too.
Title bars (on apps that draw no buttons of their own) come in four styles, each shown as a preview: Soft (signs on
round plates), Lines (signs only), Quiet (signs while the pointer is on the bar) and Dots (red, green and amber). The
bar behind them is solid, tinted with the accent or glass, and Window Look also sets the size, the buttons' side and
where the title goes, or hides it. The maximise button (and a double click on a
title bar, and an app's own button) switches a window between tiled and floating: a floating window tiles beside the
others on its screen, a tiled one floats back where it was (centred the first time), like Super+T. F11 or Super+F
makes a window fullscreen. Window Look → Maximise button switches it to filling the screen instead. Drag a floating
window to the left or right edge of the screen to tile it on that side: it takes that half and the other windows
share the rest (alone on its desktop, it floats into that half). The top edge maximises it, and an outline shows
the spot before you let go (Windows → Snap to screen edges). The window menu (⋯ on a title bar, or Super+Z) snaps
the same way: a half, two thirds or one third on a side, or the top or bottom half, tiles the window there and the
others make room; a quarter, the middle third and Big, centred float it into place. If the title bars are missing
after a Hyprland update, they are rebuilt at the next login (about 20 s); `hypr-plugins build` does it now. Chrome works the same, dragged by its tab strip or by a tab. A maximised
window keeps the gap at the screen edges. To have every new window open floating instead of tiled, use the Control
Center's Floating tile, add the Floating windows item to the menu bar, or Windows → Open new windows floating.
Spotlight always opens in the middle of the screen the pointer is on, the same from the dock, the bar and the
shortcuts, and it opens at once (even the first time after login). Settings → Search & Launcher picks one of three
styles: **Spotlight** (the default: a compact bar with your suggestions until you type,
then a Top Hit and one-line results), **Panel** (wider, with a detail pane beside the results: open, pin, more) and
**Launchpad** (the whole screen darkened, every app as a big icon, category tabs; typing filters the apps). Adjust sets
size, corners, the dim behind it, key hints and how many results; Home picks what shows before
you type (up to five frequent apps and three recent items in one list, each opened with Alt and its number, and the quick
actions as buttons under it) and which quick actions, all of them shown, in your order (Recent leaves them out). Apps made
for another desktop, such as Xfce's settings, are found but come after your own. Settings → Default Apps picks the default terminal.

**Quick Look.** In Spotlight's results, move onto a file or folder with ↑↓ and press Space (Ctrl+Y works any time):
a large preview opens (images, the first three PDF pages, a frame of a video, the first lines of text or code, a
folder's listing). ↑↓ go on to the next result, Enter opens the file, Space or Esc closes. Space only previews after
you have moved with the arrows, so it still types a space while you search. From a file manager, add a custom action
that runs `qs ipc call quicklook open %f` (Thunar: Edit → Configure custom actions; Nautilus: a script in
`~/.local/share/nautilus/scripts`). Turn it off in Search & Launcher → Search.

**Launchpad.** The Launchpad style shows your apps in pages; the dots under them say where you are. Turn pages with
a swipe, the scroll wheel or touchpad, ←→ past a page's edge, PageUp/PageDown, or a click on a dot. On All, with
nothing typed, the order is yours: hold an icon, then drag it where it should go (towards the screen's left or right
edge to reach another page). Drop it on another app to make a folder, or on a folder to add it. Click a folder to
open it, click its name to rename it, drag an app out of it to take it out; Esc closes it. Search & Launcher → Apps and results →
Launchpad arrangement → Reset goes back to A to Z.

**Converters.** Type a conversion and the answer is the top hit; Enter copies it. Units: `5 km in mi`, `70 f to c`,
`2 gb in mb`, `100 km/h in mph` (length, weight, volume, data, speed, time, area, energy, temperature). Money:
`100 eur to ron`, `$20 to eur`, with the European Central Bank's daily rates (fetched at most once a day, kept in
`~/.cache/hyprism/ecb-rates.xml`; offline the last ones are used and the result says how old they are). Time zones:
`time in new york`, `tokyo time`, `3pm tokyo`, `10:30 est`. Dates: `days until 25 dec`, `days since 1 jan 2020`,
`today + 90 days`, `in 3 months`. Search & Launcher → Search turns them off and refreshes the rates.

## Settings

`Super+I` (or from the Control Center). The search field finds a page by its name or by words like "dark",
"border", "update" or "timezone". Every control works by keyboard: Tab moves, Space or Enter presses, arrows
change a choice or a slider, Page Up and Page Down scroll the page.

| Group (sidebar) | Pages |
|---|---|
| **Home** | What needs attention, the state of things, quick switches, what you changed lately |
| **Network** | Wi-Fi & Network, VPN & Connection, Bluetooth, Phone |
| **Appearance** | Theme, Wallpaper, Icons & Cursor, Window Look |
| **Desktop** | Menu Bar (with the system monitor), Dock, Control Center, Weather, Calendar |
| **Windows & Workspaces** | Window Behaviour, Workspaces, Mission Control, Hot Corners, App Rules |
| **Notifications & Focus** | Notifications, Focus, On-Screen Display |
| **Displays** | Displays, Night Light, Shared Monitor |
| **Sound** | Sound |
| **Keyboard & Mouse** | Keyboard, Keyboard Shortcuts, Mouse & Touchpad, Touch & Tablet (with a touchscreen or the on-screen keyboard) |
| **Power & Lock** | Battery & Power, Lock & Sleep, Lock Screen, Power Menu, ASUS Hardware (only with `asusctl`) |
| **Apps** | Installed Apps, Default Apps, Startup Apps, Terminal |
| **Search & Tools** | Search & Launcher, Actions, Clipboard, Screenshots |
| **Privacy & Accessibility** | Privacy, Accessibility |
| **System** | About, Updates & Backups, Storage, Language & Region, Date & Time, Your Account |

A dot after a setting means you changed it: click the dot to put its default back. **Undo** (`Ctrl+Z`, or the button that
shows after a change) takes back the last change. `Alt+Left` and `Alt+Right`, or the mouse's side buttons, go back and forward.

Everything applies right away except language (next login) and lid and power button behaviour (a system file set by the `laptop` module).

## Your files

Everything you change in Settings is saved in **one file on your computer**, never in git:
`~/.config/quickshell/settings.json`. The shell writes the files other programs read from it (and applies them
live), so those are outputs: edit Settings or `settings.json`, not them.

| File written from `settings.json` | For | Settings page |
|---|---|---|
| `~/.config/hypr/settings/hypridle.conf` | hypridle: dim, lock, screens off, sleep | Power → Lock & Sleep |
| `~/.config/hypr/settings/input.lua` | Hyprland: keyboard layouts, repeat, touchpad, pointer | Keyboard & Mouse |
| `~/.config/hypr/settings/displays.lua` | Hyprland: screen arrangement, modes, scale, rotation | Displays → Screens |
| `~/.config/monswitch.conf` (`.off` while off) | `monswitch`: a monitor shared with another computer | Displays → Shared Monitor |
| `~/.config/hypr/settings/keybinds.lua`, `windows.lua` | Hyprland: your shortcut changes, window behaviour | Input → Keyboard Shortcuts, Windows |
| `~/.config/hypr/settings/theme.lua`, `hyprlock-theme.conf` | Hyprland and the lock screen: the theme | Appearance → Themes |
| `~/.config/hypr/settings/language.lua` | apps' language and formats (next login) | About → Language & Region |
| `~/.config/ghostty/theme.conf`, `~/.config/fuzzel/theme.ini`, `gtk-3.0/` + `gtk-4.0/hyprism.css` | terminal, emoji picker and GTK apps: the theme's colours | Appearance → Themes |
| `~/.config/hypr/settings/wallpaper` (a link; for a video, to its still frame in `~/.cache/hyprism/live`), `shared.lua` (while a shared monitor is away) | hyprpaper and hyprlock (a video plays in mpvpaper over it); monitors.lua | Appearance → Wallpaper; Shared Monitor |

Kept outside `settings.json` on purpose: `~/.config/autostart/*.desktop` (Startup Apps; the standard autostart
folder) and `~/.local/share/icons/` (Icons and Cursor → Add theme). Your own themes: `~/.config/hyprism/themes/`.

A missing file means "use the defaults", so deleting one resets that part (`./install.sh` puts back the ones
Hyprland needs). The defaults are in `config/quickshell/.config/quickshell/ConfigData.qml`,
`config/hypr/.config/hypr/defaults/` and the Hyprland modules. These files are real files in `~/.config`, never
inside the repo folder.

## Screens

- Plug a screen in and it works. Arrange and scale screens in Settings → Displays.
- Each screen's mode, scale and position are remembered by the monitor itself (its make, model and serial), so it
  comes back as you left it on any port. Two identical monitors without a serial fall back to the port name.
- Settings → Displays → Presets: save the layout on screen as a preset, apply it later, mark one as the default,
  or let it apply itself when exactly its screens are connected (a notice with Undo shows). Quick layouts
  (Extend, Mirror, Laptop only, External only) are made from what is plugged in. Identify shows a number on each
  screen. A layout that would leave no screen on, or with overlapping screens, is refused. Screens that don't
  touch get a warning under the drawing (the pointer can't cross a gap) and a Snap together button.
- Settings → Displays → Main screen: notifications, volume and brightness messages show there, and workspace 1
  and the pointer start there at login; "Where I'm working" (the default) follows the focused screen. "Menu bar
  only on the main screen" gives the others the whole height.
- Super+P opens the display switcher: Extend, Mirror, Only one screen, or a preset. From a terminal:
  `qs ipc call displays preset <name>`, `displays mode extend|mirror|only:<screen>`, `displays list`,
  `displays identify`, `displays save <name>`, `displays snap`.
- Settings → Displays → Advanced: adaptive sync (off, on, fullscreen only), start new screens at their highest
  refresh rate, sharp old X11 apps, automatic HDR colour, and telling the screen what is playing. They sit under
  `_options` in `~/.config/hypr/settings/displays.lua`.
- The Control Center's Brightness list shows how the screens are used (Extended, Mirrored, Only one) with more than
  one screen or a saved preset; a click opens the display switcher.
- Old X11 apps look slightly smaller on scaled screens (`xwayland.force_zero_scaling`); that is on purpose.

### A monitor shared with another computer

`monswitch` hands a monitor to another computer over DDC/CI and back (`Super+M`, Control Center), moving your
desktops off it while it is away (it mirrors a screen here so the monitor keeps a signal). Needs the
`ddc-monitor` module. Turn DDC/CI on in the monitor's menu, then **Settings → Displays → Shared Monitor**: pick the
monitor and its two inputs, Save. It follows switches made on the monitor's own buttons too. Several monitors going to
the same other computer: **Also switch** adds up to three more; they hand over and come back with the first one, whose
input decides which side is showing (its own buttons are the ones followed).

## Keyboard and screen readers

- `Super+F6` moves the keyboard to the bar: Left / Right or Tab move along it, Enter or
  Space opens the item, Esc leaves.
- In panels and Settings, Tab moves between controls (a ring shows where you are), Space or Enter presses,
  Left / Right changes a slider or a choice, Up / Down a dropdown.
- Settings → Appearance has the text size and the cursor size.
- The shared controls (switches, choices, buttons, sliders, dropdowns, bar items, notifications) have names for
  screen readers. Quickshell's layer-shell panels are only partly exposed to screen readers, and this has not
  been tested with Orca.

## Your hardware

- The installer looks at your computer and writes what it finds to `~/.config/hyprism/hardware.toml`.
- `./install.sh detect` looks again, rewrites the file and prints it.
- A value is wrong? Add it under `[override]` at the end of the file, for example `display.internal = "eDP-2"`.
  Detection never changes that part.
- `./install.sh modules` lists the modules as on or off, and why. `./install.sh --with NAME` or `--without NAME`
  turns one on or off; your choice is kept under `[override]`; run `./install.sh` to apply it.
- Details: [hardware.md](hardware.md), [modules.md](modules.md).

Hardware features appear on their own (`Machine.qml`):

| Feature | Appears when |
|---|---|
| ASUS Hardware page, charge limit, ROG action | `asusctl` is installed |
| Keyboard light button | a `/sys/class/leds/*kbd_backlight` exists |
| Shared monitor button, `Super+M` | `~/.config/monswitch.conf` exists |

### Wi-Fi and Bluetooth

- **VPN & Connection**: add a VPN from its `.ovpn` or WireGuard `.conf` file and switch it on and off, pick the DNS
  servers, keep a fixed address, share your internet as a hotspot (with a code to scan), and see the data used.
Settings > Network. Click a network or device to open its details; click a value there to copy it.

- **Wi-Fi & Network**: **Refresh** scans again. **Show** beside the password field shows what you type (the Control
  Center's list has it too). The connected network's details hold its addresses, **Join automatically**, **Share this
  network** (its password and a code for a phone's camera) and **Forget**. Hidden networks
  are in the full editor, at the end of **VPN & Connection**.
- **Bluetooth**: **Search** looks for new devices for 30 seconds; it starts by itself when nothing is connected.
  To pair from the other side, turn on **Visible to other devices**. Rename or forget a device in its details.

### Your phone

Settings > Network > **Phone** links an Android phone (or an iPhone) through KDE Connect. Install the
KDE Connect app on the phone; on this computer `kdeconnect` comes with the full setup, or click **Install** on the
Phone page or tile. Open the app on the phone on the same Wi-Fi, then **Pair** on either side and accept on the other.

- The Control Center's **Phone** tile shows the phone's battery; its list rings the phone, sends files and has the
  switches below. The launcher has *Ring my phone* and *Send files to my phone*.
- **Notifications**: the phone's appear as normal notifications here, so Do Not Disturb and Focus apply to them.
- **Clipboard**: copy on one, paste on the other. **Remote**: the phone's KDE Connect app plays, pauses and skips
  this computer's music and video. The phone's own player shows in the Control Center's media block.
- `qs ipc call phone status | ring | pick | send <file> | refresh`.
- When the phone asks to pair, the Phone page shows **Accept** and a key: accept only if the phone shows the same one.
- Phone not found with a firewall on? KDE Connect uses ports **1714-1764, TCP and UDP**. Hyprism doesn't change
  firewall rules; allow them yourself, e.g. `sudo ufw allow 1714:1764/udp && sudo ufw allow 1714:1764/tcp`, or
  `sudo firewall-cmd --permanent --add-service=kdeconnect && sudo firewall-cmd --reload`.

## Your own config

The files Hyprism links into `~/.config` are the repo's own: editing one changes the repo, and `hyprism update` then
won't pull until you commit or undo it. Put your own changes in these files instead. They are yours, not links, so
updates and `./install.sh uninstall` leave them alone, and they load last, so they win:

| For | Your file | What goes in it |
|---|---|---|
| Hyprland | `~/.config/hypr/user.lua` | Lua, like the files in `~/.config/hypr/modules/`: binds, rules, settings. A mistake shows in `hyprctl configerrors`. |
| Ghostty | `~/.config/ghostty/user.conf` | Ghostty settings, e.g. `font-size = 13`, or `command = bash` for another shell than fish. |
| Fish | any new file in `~/.config/fish/conf.d/` | aliases, functions, variables; `~/.config/fish/config.fish` is yours too. |
| Starship | a copy of `~/.config/starship.toml` under another name | point fish at it: `set -gx STARSHIP_CONFIG ~/.config/my-starship.toml` in a `conf.d` file. |

Most things have a place in Settings, which keeps them in `~/.config/quickshell/settings.json` (yours as well).
`./install.sh doctor` lists any other file you added to a folder Hyprism manages.

## Recovery

A broken setting or theme never needs a reinstall. More: [troubleshooting.md](troubleshooting.md).

| What | Do |
|---|---|
| The desktop looks wrong or unusable | `desktop-reset` in a terminal (`Super+Return`): your Settings files move to `~/.local/state/hyprism/reset-<time>/` (nothing is deleted), and the shell and Hyprland restart on the defaults. `desktop-reset shell` resets only the bar, dock, theme and panels. Copy a file back to undo. |
| A settings change went wrong | Settings → Updates & Backups: restore points are made at every start and before a change of displays, shortcuts or actions (the newest 10 are kept). Restore one, delete the ones you don't need, or export your settings to a file and import them on another computer. `settings-snapshot list` / `restore ID` from a terminal. |
| `settings.json` was damaged | The shell keeps it as `settings.json.broken` and starts on the defaults. Repair it and copy it back, or leave it. |
| One part is wrong (keys, displays, input, idle) | Delete that file in `~/.config/hypr/settings/`; Settings writes it again. |
| Hyprland shows a red error bar | `hyprctl configerrors` names the file and line. |
| Bar or dock missing or frozen | `shell-stop` (it starts again in 3 s), check `qs log`; still broken: `desktop-reset shell`. |
| Notifications stop showing | Another daemon took over (for example `mako`): `pkill mako`. |
| A shortcut does nothing | Settings → Keyboard Shortcuts shows what it is set to; `hyprctl configerrors`. |
| No working screen at all | `Ctrl+Alt+F3` for a text console, log in, run `desktop-reset`, then `Ctrl+Alt+F1` (or reboot). |
| Is everything in order? | `./install.sh doctor` |
| Remove Hyprism | `./install.sh uninstall` (`./install.sh backups` lists backups; `--backup NAME` picks one). |
