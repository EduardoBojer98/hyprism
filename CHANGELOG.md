# Changelog

All notable changes to Hyprism. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## Unreleased

### Added

- Settings → Fonts: every installed font shown as it looks, with a search, and your own fonts from a file, a .zip or a folder.
- Settings → Workspaces: choose the workspace each screen starts on, with dynamic workspaces too. It counts while the screen is
  connected; unplug it and its workspaces work like any other, also the fixed ones, which used to stay behind.
- Your own events in the calendar: Settings → Calendar → Your calendars takes a Google, Nextcloud or other iCal address, or an
  .ics file. They show in the calendar, the Calendar widget and "Coming up". Read only; the addresses stay in a private file.
- Settings → Updates & Backups says which program backs up your files and when it last did, and Settings → Home warns when there
  is none or the last backup is more than two weeks old.
- Searching in Settings finds what is inside a bar item's own settings, such as the clock's weekday, and opens them.
- The desktop's own words can be in another language: Settings → Language & Region → Language of the desktop. Serbian (Latin) is
  started, with the page names, groups and buttons; the rest stays in English. A language is one file in `lang/`.

### Changed

- The font you choose reaches every app that follows the system font: Qt, Electron and Flatpak apps as well as GTK, and the
  desktop's big numbers. Flatpak apps get read access to `~/.config/fontconfig` for it.
- Settings → Workspaces is redrawn: a card per screen with what it starts on and the workspaces it keeps, and one switch for fixed
  workspaces. The font and text size moved from Settings → Theme to Settings → Fonts.
- Much less work for the graphics card while something moves on screen: the island, the dock and the widgets are blurred only
  when they are see-through (light mode, or the frosted dock), instead of all the time.
- Caffeine turns off after two hours, unless you chose another time in Settings → Lock & Sleep;
  it used to stay on until turned off, which is still there as Always.

### Changed (widgets)

- The widgets are redrawn, each in a colour of its own: the weather is the sky outside, now playing takes the colours of the
  cover, notes are a yellow sheet, and rings, bars and figures move to their value when the panel opens.
- They sit on a grid of four columns, in sizes from 1 × 1 up to 4 × 6, and a bigger size shows more: Weather adds the hours,
  the days and then wind, humidity, UV and sun times; Calendar the whole month; System a graph each and the busiest apps.
  Your widgets keep their place and get the size nearest to the one they had.
- Settings → Widgets is the panel itself: drag to move, drag a corner to resize, click one for its sizes and its settings,
  and add from a list you can search. New: three ready-made panels.

### Added (widgets)

- Six widgets: Countdown, Habits, Apps, Quick controls, Photos and GitHub activity (it needs the `gh` command, signed in).
- Right-click a widget to edit the panel.
- Every widget has a pencil while you edit the panel or in Settings → Widgets: it opens a popup with that widget's size and all its
  settings, instead of a long list at the end of the page. Clicking the widget does the same.
- Settings → Widgets → Screen → All screens puts the desktop widgets on every screen, not just one.

### Fixed (widgets)

- Widgets on the desktop no longer show "Edit widgets" when you scroll to the end.
- Resizing a widget by its lower right corner: an outline follows the pointer and the widget takes the nearest size as you
  go. A widget in the right half can grow too, a short drag no longer jumps to another size, and the button keeps its icon.
- Moving a widget: it can be dropped on free cells, the panel scrolls along at its top and bottom, and Escape puts it back.

### Fixed (menu bar)

- The clock in the middle follows its own settings: date, seconds, order, separator, formats and 12 or 24 hours. It shows the
  date unless you turn it off or the Date item is beside it.
- Weather, date, media and notifications in the middle follow their settings too: click, right-click, scroll, tooltip and,
  for the weather, its label, icon and levels. A second clock in the middle shows as well.
- Tooltips show again on every item in the bar.
- "Update every" on the processor, graphics and memory items works at once, a label of your own shows on every item that
  offers one, and items no longer offer settings that do nothing for them.
- A bar with the Battery item shows the battery once, and the Widgets button opens the panel on its own screen.

### Fixed (speed)

- The shell draws about a third as much while nothing happens. The glint on a charging battery passes with every percent
  gained instead of every few seconds, and the coding agents' Clawd works in bursts and cheers now and then instead of
  without a pause: both redrew the bar and the widgets on every screen all the time. Rain and snow in the Weather widget fall
  when it appears and under the pointer, then rest.
- If the shell crashes, no crash window opens over your work, and the bar comes back within seconds.

### Fixed (Settings)

- In a narrow window every page fits again: a long row of tabs or choices wraps instead of pushing switches off the edge.
- Search finds the settings inside a widget's popup and opens it, and a setting that is hidden until another one is on
  takes you to its group instead of the top of the page.
- Default Apps and Language no longer say something is missing while they are still looking, and the fan curves say so when
  they can't be read.

### Changed (Control Center)

- The Control Center is one grid of blocks, as on a phone. Any block goes anywhere and comes in several sizes. The
  pencil at its top edits it in place: drag a block to move it, its corner to resize it, "-" to take it off, or add one
  from the list below; Undo and Done are at the top. By keyboard: the arrows move a block, + and - resize it, Delete
  takes it off.
- Four layouts, each with its own arrangement: Orbs (circles, pills and upright sliders, the standard one), Tiles (the
  whole tile lights up), Rows (a list with names and states) and Shelf (wide and low). Their lists of networks, devices
  and modes open differently: out of the block, as a page, under the row, or beside the blocks.
- Settings → Control Center shows the layouts, the blocks to arrange, the sizes of the one you pick, and a search that
  adds apps, your actions and Settings pages as blocks.
- Dragging a block's lower right corner resizes it as in the widget panel: an outline follows the pointer, the block takes the
  nearest size, and Escape puts it back. A block can also be dropped on free cells, and most come in more sizes, such as
  three cells wide, taller sliders and a large square with the name under the icon.
- The number on a slider in Tiles stays in sight at 100 %.
- Your arrangement is carried over to Orbs, with a restore point from before (Settings → Updates & Backups). The buttons
  that stood at the bottom are blocks now; one that ran a command is in Settings → Actions.
- Gone: the Borderless style, which only hid the panel's edge.
- The panel is 300 px wide unless you set another width (Settings → Control Center → Width), and a wider one gets longer
  blocks, not taller ones.
- Escape closes an open list first, then editing, then the panel, also after Tab moved into it.
- The icons in the round buttons stand in the exact middle; some were up to a pixel to one side.

### Fixed (on-screen keyboard)

- With an external keyboard connected, a folded laptop no longer opens the on-screen keyboard by itself; the Control
  Center and the menu bar's button still show it. A wireless receiver doesn't count, as it may only serve a mouse.

### Fixed (shell restart)

- Restarting the shell after a reload no longer crashes it. Quickshell 0.3.2 crashes when it is told to quit after a
  reload, and its crash window kept the bar away. The new `shell-stop` command stops it cleanly; updates and
  `desktop-reset` use it, and it replaces `qs kill` in the guides.

### Fixed (first install)

- A keyboard that isn't US starts with its own layout: the installer reads the system's (localectl) and gives it to
  the first session, the lock screen and the themed login screen. Before, all three were US.
- Python is installed. The keyboard pictures, the layout switcher and the coding agents need it, and no package list
  named it.
- An ASUS desktop or motherboard no longer gets the ROG laptop keys in Settings → Shortcuts.
- The one-line install says so plainly when GitHub can't be reached, and installs the copy that is there when only
  the update of it failed.
- The terminal starts fish whatever your login shell is, so the prompt and greeting in Settings → Terminal work on a
  system that logs in with bash. Another shell: `command = bash` in `~/.config/ghostty/user.conf`.
- A system that only names a console keymap (`KEYMAP=de-latin1`, as archinstall writes) starts with that layout too.
- The login screen takes the layouts from Settings → Keyboard: "Use these layouts" there updates it. With several
  layouts and no switch key, Alt+Shift switches them on the login screen.
- `HYPRISM_BRANCH=develop` with the one-line install also switches a clone you already have.

### Changed (no releases)

- Installs and updates follow the branch `main`; there are no GitHub releases or tags to make. Settings → About shows
  the version and commit, and the update test starts from 2.0.0 by commit.

### Added

- A Coding agents item for the menu bar (Settings → Menu Bar → Add to the bar): Clawd, Claude Code's pixel mascot, hops
  while a session waits for you, types while one works and cheers when one has finished. It follows Claude Code (also on a
  local model), Codex and the models Ollama has loaded. Its panel shows what each asks or does, how full its context is
  and how much of your plan is used, goes to a session and starts a new one. Super+Alt+A goes to the one waiting longest.
- Permission requests of Claude Code can be answered in that panel: Deny, Allow for session or Allow once, with everything
  that will run in view. Off until you switch it on (the item's settings), as it adds a hook to Claude Code's settings.
- A widget panel (Super+D, or a Widgets button in the menu bar or dock) with 15 widgets in up to three sizes: weather,
  clock, calendar, now playing, to-do, notes, timer, system, batteries, network, storage, coding agents, world clock,
  clipboard and recent files. "Edit widgets" adds, removes, resizes and rearranges them by drag or keys. It slides in at
  the right or left over your windows, or lives on the desktop behind them and comes to the front when called
  (Settings → Widgets → Place).
- Three more designs for the on-screen display: Tile (a square with a large icon and ten cells), Fill (the whole card
  fills with your accent) and Column (an upright level). It can also sit at the left or right of the screen. Settings →
  On-Screen Display draws all four with volume, brightness, microphone, layout or Caps Lock, and shows any on your screen.
- Settings → Keyboard and Settings → Shortcuts draw the keyboard you use: the built-in one in a laptop's shape, or one you
  plug in, each with its own layout's letters. With several connected you pick which. About 1,300 models are known by
  their USB id; for the others the shape is guessed from the country they report or the layout you type, and you can set it.
  Seven sizes (laptop with or without number pad, 60%, 65%, 75%, no number pad, full) and four key shapes: ANSI, ISO,
  Japanese (JIS) and Brazilian (ABNT).
- The special keys of ASUS ROG laptops all work: the ROG key opens ROG Control Center, Aura picks the keyboard light's next
  effect, the fan key the next power mode, the touchpad key turns it off and on, and the snip key takes a screenshot
  (also Super+Shift+S). A pop-up says the touchpad's state and the power mode. Settings → Shortcuts shows what each does.
- Two dock widgets: Coding agents (Clawd, with a count when a session waits) and Widgets, which opens the panel.
- Settings → Widgets, and in Settings → Dock a gallery that draws every dock widget live; click one to add or remove it.

### Changed

- The dock's widgets are redrawn: each fills its whole tile like an app icon. The weather widget is the sky outside, media
  the cover with its progress, volume a level, battery a battery, load and network graphs, and Downloads shows the newest
  file's type. They work with the keyboard now, like the app icons.
- Laptops: a short press of the power button sleeps instead of shutting down at once. Shutting down is in the power menu.
  An install you have gets it with `./install.sh --step laptop/10-lid.sh`, from the next restart.

### Fixed

- Flatpak apps showed empty boxes instead of letters with one of Hyprism's own fonts.
- A font called Black or Light (Archivo Black) was drawn by apps as the plain family in that weight.
- On-screen keyboard: with the screen folded back it opens when you tap a text field and closes when you leave it, in
  apps and in the launcher (Settings → Touch & Tablet; on by default, was off). The menu bar gets a button to hide or open
  it while folded. It no longer stays on the screen, or stays away for good, after an app quits with a field in use, and
  a tap on its keys no longer closes the launcher.
- Settings and the menu bar showed system updates that CachyOS's own update notifier didn't: with that notifier on, they
  now show its list and change with it. "Check now" in Updates & Backups asks it to look again too.
- The dock's launcher button lines up with the app icons.
- The lock screen no longer looks frozen after the lid opens: Hyprland 0.57.2 draws nothing after sleep until the
  pointer moves, so waking now redraws every screen (`screens wake`).

## 2.1.0 (2026-12-25)

### Added

- Three more notification designs, six in all: Cover (the app's colours glow across the card), Dial (a ring counts the
  progress of a copy, or the time the popup has left) and Bubble (a chat message with the answers under it). Settings →
  Notifications shows samples on your screen, and each app's row says how many it sent and when.
- btrfs disks are checked for damage once a month (`./install.sh --only services` turns it on for an install you have), and
  the doctor notes when that is off, when the disk isn't encrypted and when it finds no backup program.
- After a restart the last thing you copied is on the clipboard again (Settings → Clipboard → Ready to paste after a restart).

### Changed

- The menu bar's icons are redrawn and show their reading: Wi-Fi arcs, volume waves, the sun's rays, a processor chip and
  a graphics card that fill up, the power mode's needle, the sky in colour, a bell that rings once when something arrives.
- The battery in the menu bar shows the charger: a green frame when it is connected, a bolt while it charges, a plug when
  it is full or holds at the charge limit (until now that looked the same as running on battery).
- The clipboard history is redrawn: day by day with the pins on top, filters for text, links, images, files and colours
  (←→), links by their site, colours as swatches, and since when it goes back. Clear asks first. It keeps 1000 copies by
  default (it was 300; a number you saved stays), and each copy is written to disk at once, so a crash doesn't lose it.
- Settings → Clipboard starts with what is kept now: how many, since when, how large and of what kind.
- The launcher is redesigned (Spotlight and Panel): a large search field with All, Apps, Files, Actions and Clipboard as
  tabs under it, one-line rows and a neutral selection that slides. Panel keeps one size while you type, and its preview
  shows pictures and lists what you can do with the result.
- The launcher's suggestions are one list from top to bottom, your apps and then what you opened lately, each opened with
  Alt and its number; the quick actions are a row of buttons under it.
- Shut down, Restart and Log out ask first in the launcher (and wherever else you put those actions). The question has buttons
  to click, and holding Enter doesn't answer it.
- The launcher ranks apps made for another desktop (Xfce's "Log Out" and settings) below your own actions and apps.
- The low battery warning waits for a real reading: starting the shell on battery could say "critically low, 0%".
- The launcher's results and actions scroll with the arrow keys again.
- The launcher selects what the mouse points at only when the mouse moves: opened under a resting pointer, Enter still
  opens the first one.
- Tapping Super opens Spotlight only for a short press, and a hot corner fires after a rest of 0.4 s (it was 0.15 s), so
  neither opens it by accident: before, holding Super and letting go did, and so did a Hyprland reload while it was held.
- The weather dropdown is redrawn: the sky over your place with the sun or the moon where it really is, a sentence that
  says when it turns wet or dry, all the hours in one chart, and the days side by side. Ten days fit without scrolling.
- The input sources dropdown draws the keyboard: point at a layout and its real letters appear on the keys, with the ones
  that differ from your current layout marked and counted. It also names the shortcut that switches layouts.
- Caps Lock shows as a filled keycap in the menu bar (Num Lock as an outlined one), and the pop-up says what the keys type
  now: ABC or abc, 123 or arrows.
- The Control Center is redrawn: the volume and the brightness are tall sliders you push up and down, beside up to four
  large tiles; the other switches are round, the power mode is one row, and the top says how the battery is doing, with
  a Settings button beside Lock and Power.
- Settings → Control Center is now the panel itself: click a piece for its options, drag it to where you want it, and add
  what is missing from the list beside it.
- The shell uses less memory, about 70 MB on a test desktop (log out and in once).
- The system monitor dropdown is laid out anew and fits without scrolling: one line says how the computer is doing, then
  four tiles, network, battery and fans, and the busiest apps by name and icon. More details holds every other reading.
- The keyboard shortcuts sheet (Super+/) fits on one screen, with readable names for the media keys.
- Volume up also unmutes.

### Fixed

- The arrow keys work in the input sources dropdown, and scroll the system panel when it is taller than the screen.
- **The bar and dock no longer disappear for a few seconds when windows close.** Closing a window made the dock restart
  every window picture, and Hyprland then dropped the shell. Pictures now stay with their window, which also saves work.
- A quick tap of Alt+Tab switches; it could leave the row of windows stuck open, or go back to the window you came from.
- Settings: the page title and the window buttons stay put while a page scrolls; rows could end up behind the buttons,
  where they couldn't be clicked.
- Caffeine stays off after you turn it off (it came back at the next login), and a timed run ends on time after a sleep.
- Turning a Focus mode off no longer undoes a wallpaper or Night Light change you made while it was on.
- Do Not Disturb turned off and on again inside its hours goes back to the schedule instead of staying on for good.
- Larger text: the Control Center, system monitor, calendar and weather panels grow with it instead of being cut off.
- The terminal picked in Settings → Default Apps is used everywhere; updates, actions and commands always opened Ghostty.
- Recording: the key pressed during the countdown calls it off (it started a second recording), and a turned screen is found.
- Volume above 100% shows its real number, scrolling on the bar can't turn the screen black, and the battery turns red at
  the level you set for the warning.
- Night Light and Auto mode follow the sun right for a weather place in a far time zone.
- Search: "days since 25 dec" counts from last year's, "31 jan + 1 month" is the end of February.
- Holidays of a country you just switched away from no longer mix in, and reordering the dock keeps pinned apps that aren't
  installed right now.
- Notifications that arrive together no longer stay half see-through.
- The system monitor's app list shows what is busy now; it showed averages since each program started, and a running
  AppImage no longer counts as a disk that is 100% full.
- Settings → Clipboard: turning off Save images or Skip passwords did nothing. **If Skip passwords is off, passwords you
  copy are now saved in the history**, as the switch says; turn it on if you don't want that.
- Laptops with an NVIDIA card next to a built-in one: Files and other GTK 4 apps no longer wake the sleeping card when
  they start, so they open about twice as fast (log out and in once).
- ASUS laptops: picking the power mode for "When unplugged" while plugged in (or the other way round) no longer
  switches to it at once, which left the laptop slow in Silent.
- Claude Desktop stays signed in: it didn't find the keyring on Hyprland, so it asked for a login after restarts. The new
  `claude-desktop` module starts it with the keyring on (quit and start the app once after the update).

## 2.0.0 (2026-12-22)

### Changed

- One look for the whole desktop: Lumen, black and charcoal with an emerald accent, built around the Dynamic Island at the
  top of the screen. The other themes and the `theme` command are gone; a saved Poster or Monolith moves to Lumen by
  itself, and migrations 0008 and 0009 remove their links. Entries below that name Pebble, Poster or Monolith describe
  steps on the way here.
- The Settings app is rebuilt: 51 pages in new groups, one place per option, and a Home page with what needs attention,
  quick switches and what you changed lately.
  - A dot marks a setting you changed; click it to put the default back. Undo (`Ctrl+Z`) takes back the last change,
    and `Alt+Left` / `Alt+Right` or the mouse's side buttons go back and forward. The sidebar follows the open page.
  - New pages: VPN & Connection (VPN files, DNS servers, a fixed address, a hotspot, data used), Privacy (which apps use
    the microphone, camera or screen; clear recent files and histories), Accessibility (larger text in apps, higher
    contrast, colour filters, zoom with `Super+=` and `Super+-`), Storage (free space, large folders, what is safe to
    remove), Date & Time and Your Account.
  - Updates & Backups lists the packages and firmware that wait, warns when Quickshell was built for another Qt version
    than the one installed, and deletes restore points, one or all (`settings-snapshot delete ID|all`).
  - Night Light and Focus are pictures of the day, and Focus can follow an app. Also new: battery history and lid
    options, a microphone check, saved looks, menu bar layouts as pictures, a keyboard map, places to try the mouse and
    keyboard, more default apps, and more screenshot, recording, startup, clipboard and weather options.
- Every popup opens at once: keys reach the shell as Hyprland global shortcuts (no `qs ipc` process per press), the
  launcher, clipboard and capture bar warm up unseen after login, hidden views are no longer built, and the launcher
  no longer looks up the pointer or stages its panel.
- The clipboard history lists in about 60 ms instead of 2 s with 300 entries (a few processes in all, not three per
  entry), and saving a copy prunes the history with one `du` instead of one per entry.
- The notification history stays folded until you click Show history.
- Screenshots open their picker from the running shell instead of starting hyprpicker and slurp and waiting for them:
  it is up about 3 times sooner and draws on the graphics card. Click the empty desktop or press Enter for the whole
  screen, see the size in real pixels, drag across screens. Pins, text from the screen and Record area use it too;
  slurp stays for when the shell isn't running. Pictures are compressed faster (somewhat larger files), and the editor
  opens in about half the time.
- Title bars are redrawn, in four styles (Soft, Lines, Quiet, Dots) over a solid, tinted or glass bar, with real icons.
- Settings lists only real choices: "Style's own", "Theme" and "Default" are gone, and what is in effect shows as picked.
  Keeping your own bar layout as a starting point is gone too.
- Blur is lighter by default (size 6, 2 passes; it was 12 and 4), which costs the GPU less than half.
- The lock screen is redrawn as three designs: Horizon (a huge clock on the picture), Tiles (a tile for each module)
  and Column (a panel beside the picture). Each is built from the same modules: date, you, greeting, battery, keyboard
  layout, now playing. They replace the clock styles and positions, whose saved choices are ignored, and theme.json's
  `lock.clock`, `lock.align` and `lock.scene` (now `lock.style`). Its Settings page is new to match.

- The power menu is redrawn as three designs, named like the lock screen's: Horizon (the action's name, huge, across the
  screen), Tiles (a tile for each, the first one large) and Column (a panel down the left). They replace the row of round
  buttons. Each says what the action does and how many windows it closes, and shows the time left for the second press. A
  key held down no longer counts as that second press. Settings > Power > Power Menu has a preview you can try safely.
- Notifications come in three designs: Tile (a picture beside the text, buttons across the foot), Capsule (one line that
  opens under the pointer) and Feed (one joined list, read by time). They replace the soft card, in the popups and the
  notification centre. They now show progress when the app sends it (copies, downloads), and the pointer on one popup
  holds all of them. In Settings > Notifications the preview is your screen: click a spot to move the popups there. Each
  priority has its time, sound and test on one row.
- Settings > Windows & Workspaces is redrawn: the window layouts, Window Look and Mission Control are pictures that follow
  your options. New options: a window on its own can go edge to edge or stay narrow, the main window's size, what happens
  when a window opens behind a full-screen one, how close floating windows stick, hiding the pointer when it rests, gaps
  in Window Look, whether you go along with a window you send, and names for workspaces (shown in the bar's tooltip,
  Mission Control and App Rules). App Rules offers the apps you have open.
- The dock's looks are named for what they are and picked from pictures: Attached (was Glass), Floating (new), Frosted
  glass, See-through (was Clear) and Icons only (was None). Floating ones keep a gap to the screen's edge, and Attached
  joins the left and right edges too.
- The workspaces in the bar are redrawn: a capsule for each one with apps, so icons stay with their number. The
  current one is tinted with the accent and its number is accent too; the tint is grey while you work on another screen.
  One that needs attention turns amber and pulses a few times.
- Mission Control opens in about half the time and costs less while open: it no longer waits for a copy of the screen or
  blurs it on every frame, each window is pictured once, and only the picked one plays live. The windows sit in rows that
  fill the screen, each with its app's icon, over the softened wallpaper. Arrows go to the window that way, Ctrl+1–9
  send the picked window to a workspace, and windows glide into place when you filter, close or move one.
- Settings > Wi-Fi & Network, Bluetooth and Phone are redrawn. Every network and device is a row that opens its details
  (a click copies a value), and each page has a button that searches again and shows when it is searching.
  - Wi-Fi: whether the internet answers, a sign-in button for hotel-style networks, addresses, band, channel and
    security, joining automatically or not, the password and a code to share a network with a phone, and saved networks
    that are out of range. A wrong password says so and asks again under the network.
  - Bluetooth: being visible to other devices, renaming, connecting automatically, battery, and a message when connecting
    or pairing fails. A new device connects as soon as it is paired; devices without a name are folded away.
  - Phone: accept or refuse a phone that asks to pair, with the key to compare, and send the clipboard.
- The Wi-Fi password can be shown while you type it, in Settings and in the Control Center.

### Fixed

- Fixed workspaces: giving a workspace a screen (Settings > Workspaces) was refused and never saved.
- Displays: adaptive sync per screen takes effect; "Only <screen>" from the switcher or a preset no longer undoes itself;
  only scales the resolution can have are offered; a screen that comes back from off and mirroring shows its bar again;
  a second change during the countdown still goes back to the layout you had; a screen that is off keeps its sync and
  10-bit choices. Renaming a preset puts the cursor in the field, Esc cancels, and the field closes after Enter.
- Settings stops looking for Wi-Fi networks and Bluetooth devices when it is closed, and a scan no longer rebuilds the
  list under the pointer.
- Tab reaches the text fields in Settings, and goes on from them to the next control.
- The screenshot editor no longer starts with two error messages: Satty had renamed or dropped two options in its config.
- A setting changed in the few milliseconds while another was being saved no longer goes back to its old value.
- Window motion applies whichever motion look is picked, and the app picker for Control Center shortcuts works.
- Ghostty no longer shows a dark band under the title bar: it blurs its whole window itself.
- A second install no longer writes and records `/etc/sudoers.d/hyprism-pwfeedback` again (a root-only file is read
  through sudo).
- The Control Center tile tooltips, and the Control Center preview in Settings, show as they really look.
- The lock screen's Brightness works with Blur off, its size follows the screen (it was tiny on a 4K one), a photo that
  isn't square is cropped to a circle, and the preview in Settings is as bright as the real thing.

### Added

- Settings > Appearance: Blur strength, and a reset for the page. Window Look sets the border's width.
- The Control Center ends in a row of your own shortcuts (an app, an action, a Settings page or a command, up to 6),
  edited in Settings > Control Center > Shortcuts or from the pencil at its end; it fits without scrolling, extra
  buttons fold behind "N more", and its editor is fully modular (presets and layouts are gone).
- Spotlight has three styles, Spotlight (compact bar, the default), Panel (with a detail pane) and Launchpad, and
  always opens in the middle of the pointer's screen. Before you type it suggests up to three frequent apps and three
  recent items, and shows all your quick actions.
- Dock widgets have options, edited in a popup sheet (clock face and seconds, date, weather, battery percent, system
  load metric, network direction).
- The workspace indicator shows each workspace's apps as icons, the current one on a sliding accent pill.
- sudo shows a `*` for each key you type at its password prompt (`/etc/sudoers.d/hyprism-pwfeedback`).
- A + after the bar's workspaces opens a new one on that screen and goes there (Settings > Workspaces > New workspace
  button; dynamic workspaces only).
- Mission Control shows every open window (this workspace's first, each badged with its workspace) or just this
  workspace's (Settings > Mission Control > Windows); type to filter, Delete, a middle click or the ✕ closes a window.
- Settings > Power > Power Menu: pick the layout from pictures of the real menu (a new Row of round buttons among them),
  drag the actions into order or take them out, and turn off the second press or the name and uptime line.
- The terminal greeting fits any window (scripts/greeting-card): the picture beside the card when there's room, a
  smaller Pokémon, the card alone, the card shedding its swatches, usage and hardware rows from the bottom, long
  lines cut with `…`, then one line; a bonsai grows to the window. Checked from 200x60 down to 15x3.
- Control Center power mode: Silent, Balanced and Performance side by side with their speedometer, one click picks
  (soft tiles in Pebble, caps blocks on a hard shadow in Poster, `[󰾆 silent] 󰾅 balanced [󰓅 perf]` in Monolith).
- Monolith's Control Center rows show their icon: `[x] 󰖩 wi-fi`.
- Control Center dropdowns (Wi-Fi, Bluetooth, Focus, Caffeine, Phone) in each theme's voice: a soft card in Pebble;
  a block on the hard shadow with caps title, bold Settings link and solid action in Poster; a `// wi-fi` readout on
  an accent rail in Monolith, `[x] on` for the switch, `>` on the one in use, `[join]` actions, `-> wi-fi settings`.
- A tile with a dropdown shows it the theme's way: a hairline and chevron (Pebble), a corner block in the second
  accent once open (Poster), `>` turning to `v` (Monolith); no more grey plate when open.
- Monolith's Control Center headers run a dot leader to their detail (`// sound ······ 100%`), every section lines
  up on one edge, and the panel's own corner brackets replace the brackets round each section.
- A launcher structure per theme (theme.json `launcher.layout`): Pebble's `grid` (a big search pill, a Recent row,
  icons on squircle plates, a selection that springs in), Poster's `sheet` (the query as a display header, big rows
  with a letter index and a category tag, an inverse selection on a hard shadow) and Monolith's `prompt` (numbered
  text rows, a `>` marker, matches in accent, `[enter] open` hints). The theme's card in Settings > Search &
  Launcher draws the same structure.
- The Control Center takes its structure from the theme (theme.json `popup.layout`): Pebble's soft cards with fat
  pill sliders, round icon wells, toggles with their state and a media card tinted by the album art; Poster's bento
  grid (wide Wi-Fi and Bluetooth, a big first toggle, solid blocks when on, hard shadows that collapse on press,
  section names in the display font); Monolith's text HUD (`// sound`, `vol [████████░░] 80`, `[x] wifi  name`,
  `mode: <balanced>`, brackets around each section that draw in on open). Sliders still drag, scroll and step with
  the arrows; every toggle still toggles. The layout gallery in Settings > Control Center draws
  each layout in the theme's structure too.
- Notifications built three ways (theme.json `notify.kind`), banners and the notification centre alike: Pebble's
  soft `card`s with the icon in a soft circle and a folded group peeking out as two card edges; Poster's `block`s with
  a thick accent bar, a display-font title and a hard shadow, sliding in from the left with a small overshoot, red
  when urgent; Monolith's log `line`s (`23:19 [app] title — body`, newest on top, actions as `[open] [dismiss]`)
  that type in. Reduced motion keeps a plain fade and shows a line whole.
- A lock screen and power menu per theme (theme.json `lock.scene`, `power.style`). Pebble: a centred clock, a
  time-of-day greeting, a soft password pill and a now-playing pill. Poster: the stacked clock on a paper panel with
  colour blocks and a hard-shadowed field; the power menu is giant blocks with their key. Monolith: a boot log that
  types in once the lock is drawn (`[ ok ] session locked`, then `login:`, `password: ****` and the keyboard
  `layout:`), and a numbered power menu. The power menu
  now takes keys in every theme: L lock, S sleep, H hibernate, O log out, R restart, P shut down, or 1–6.
- A signature feel per theme (theme.json `feel`), full motion only: Poster's buttons push into their hard
  shadow, Pebble's sink and spring back and its panels land with a small overshoot, Monolith's focus is a reticle that
  closes in and its popup brackets draw in from the corners.
- Settings previews: a small drawing of your screen on Menu Bar, Dock, Notifications (the OSD) and Hot Corners
  that follows each pick (place, size, shape, gap, corner actions); a Ghostty window on Terminal with its palette,
  cursor, blink, background and padding, which types a command to show the typing effect; a timeline on Lock &
  Sleep of what happens while you're away, plugged in and on battery; the pointer at the picked size on Cursor.
- Settings search finds single settings, not only pages: results say "Page › Group", and opening one scrolls to
  the row and flashes it. Ctrl+F focuses search; a narrow window has a search button.
- Reset to defaults on Lock & Sleep, Keyboard & Touchpad, Window Look and Terminal.
- Settings > Appearance > Terminal (its own page): theme colours, Ghostty's cursor (shape, blink, an animation), background and padding, live;
  fish's transient prompt and greeting (off, fastfetch, or a random Pokémon in fastfetch's logo slot, 1 in 16 shiny;
  pokemon-colorscripts) for new shells. A picked cursor shape stays at the prompt (Ghostty's shell integration no
  longer turns it into a bar). "Theme" takes each theme's own terminal look
  (theme.json `term.cursorStyle`, `blink`, `padding`). The cursor animation is our own shaders: a smear follows a jump, and a typing effect to pick (Pulse: a
  ring pops out of the cursor; Sparks: sparks fly up and fall; Ghost: a sinking afterimage; Ripple: a wave that
  bends the text; or None), only in full motion and on AC.
- The fastfetch greeting is a card on a rail in the terminal's palette: system, hardware (model, CPU threads, each
  GPU and screen) and usage bars, packages split by source (pacman, flatpak, ...). The Pokémon sits in one fixed
  box with its Pokédex number and name under it, so the card never moves.
- A Bonsai greeting: a tree grown fresh for every shell (cbonsai, through scripts/bonsai-card) with a short
  fortune under it (fortune-mod).
- Each theme has its own prompt and greeting card (theme.json `term.prompt`): Pebble rounded pills, Poster square
  blocks on a heavy rail with caps headings, Monolith an ascii HUD with `[brackets]`, `>` bullets and `[####..]` meters.
- The starship prompt sits on the same rail and shows a failed command's exit code, background jobs and the clock.
- Each theme draws its own volume/brightness OSD (theme.json `osd.style`): Pebble a thin bar, Poster a big number
  over ten blocks, Monolith a mono `[████░░]` meter.
- Modules in Settings > About: every optional part and hardware module this computer can use, whether it is on and
  a button that turns it on (the installer runs in a terminal) or off. `./install.sh modules --json`
  gives the same list.
- The welcome names the modules set up for this computer, with a button to switch them.
- Your own config that updates leave alone: `~/.config/hypr/user.lua` and `~/.config/ghostty/user.conf` load last,
  so they win over Hyprism's files without changing the repo (USER-GUIDE, "Your own config").
- `./install.sh --no-trust`: answers no to the questions that trust other people's code or give root-level rights
  (AUR builds, COPR and RPM Fusion repos, the docker group), with `--yes` too, for a careful unattended run.
- A failed module step names the command that runs it again (`./install.sh --step MODULE/FILE`); failed packages
  say `./install.sh --only packages` tries again.
- A notice at login when the computer's hardware changed since Hyprism looked at it (a new graphics card, a
  battery, a touchscreen): run `hyprism detect`, then `hyprism`, to set up what fits. Each change is announced once.
- Launchpad: apps in pages with dots, turned by a swipe, the scroll wheel or touchpad, the arrows or PageUp/PageDown,
  instead of one long scroll. Hold an icon and drag it to move it; drop it on another app to make a folder (named for
  what they have in common), on a folder to add it. A click opens a folder in place, where its name can be edited
  and an app dragged out. Your order and folders are kept; Settings > Search & Launcher > Adjust resets them. The
  category tabs scroll sideways on a narrow screen, and a short screen gets smaller icons rather than one row.
- Converters in Spotlight, beside the calculator: units ("5 km in mi", "70 f to c", "2 gb in mb"), money ("100 eur to
  ron", rates from the European Central Bank fetched at most once a day and cached; offline it uses the last ones and
  says how old they are), time zones ("time in new york", "3pm tokyo") and dates ("days until 25 dec", "today + 90
  days"). Enter copies the answer. On/off and a rates refresh in Settings > Search & Launcher > Search.
- Quick Look: in Spotlight, move onto a file or folder with the arrows and press Space (or Ctrl+Y) for a large
  preview over the screen: images, the first PDF pages, a video frame, the first lines of text and code, a folder's
  listing. Arrows move to the next file, Enter opens it, Space or Esc closes. A file manager can call it too:
  `qs ipc call quicklook open PATH`. On/off in Settings > Search & Launcher > Search.
- Focus modes: Work, Client call and Sleep, or your own (Settings > Focus). Each sets Do Not Disturb with chosen apps
  let through, and optionally a wallpaper, apps to open, Night Light and Caffeine, put back when it ends. Switch from
  the Focus tile, the launcher, a schedule (days and times) or `qs ipc call focus set <name>|off|toggle`; the bell
  shows the mode on.
- Phone: link your phone through KDE Connect (Settings > Network & Bluetooth > Phone, a Control Center tile). Battery
  in the tile, ring the phone, send files (also as launcher actions), its notifications through the shell's own,
  clipboard sync and remote control switches, pairing and clear empty states with a one-click Install or Start.
  `kdeconnect` joins the apps package group; `qs ipc call phone ...`.
- Keyboard Shortcuts: a From apps group lists the shortcuts apps ask for through the desktop portal (OBS,
  Discord and the like, from `hyprctl globalshortcuts`) and gives each a key that works even when the app is in the
  background (`keybinds.portal`).
- Actions: a command's program is checked as you type: one that isn't installed or on PATH shows under its field
  (Command, Turn off with, A command succeeds) with what to do, or "Did you mean" the closest command for a typo,
  instead of exit code 127 later. Save asks once more and then keeps it ("Save anyway").
- Displays: a Main screen choice (notifications, volume and brightness messages, workspace 1 and the pointer
  start there; optionally the only screen with the menu bar), and a warning with Snap together when screens leave a
  gap the pointer can't cross (`displays.main`, `displays.barOnMainOnly`, `qs ipc call displays snap`).
- Settings: Page Up and Page Down scroll the page, wherever the keyboard focus is; `qs ipc call settings scroll`
  takes top, bottom, +N/-N pixels or a group's title. The test desktop (`tests/nested.sh scroll`) uses it.
- Search & Launcher: the five styles now work differently, not just sit elsewhere: Spotlight is the macOS bar alone
  until you type, Launchpad lays every app on the dimmed screen with no sheet (dark themes), Drawer opens on today at a
  glance with big card rows, Sidebar is a dense one-line list, Terminal has plain text rows with a kind column and no
  icons. The style gallery draws each one that way. New Adjust settings: size (80-130 %), rows (standard, compact,
  cards, text), the screen behind it, corners, second lines, key hints and results at most; Suggestions chooses
  glance, frequent apps, recent and quick actions. "Before you type" now follows the style by default.
- Search & Launcher, round two: Launchpad redone as a full-screen grid on a dark scrim in every theme (light ones too),
  a small search field, text category tabs, large icons that lift and glow instead of a filled box, a quick wave as
  it opens and whole rows only; typing filters the apps. Spotlight follows macOS closer: "Spotlight Search", light
  query text, one-line rows with a larger Top Hit, solid selection, no key hints. Every style shows app icons by
  default (Terminal included; Rows → Text keeps plain text). Pick your quick actions in Suggestions
  (`launcher.quickActions`); Recent leaves them out.
- Motion: popups opened from a shortcut (launcher, Control Center, calendar and the rest) now fade and grow in
  quickly instead of snapping; the launcher's views and right-click menu fade in, its selection eases, and Settings
  pages fade up when you switch. "Motion: off" still turns all of it off.
- Control Center: a gallery of layouts in Settings > Control Center (Classic, Essentials, Mixer, Grid, Minimal),
  each drawn from its own sections, tiles and style; pick one, then edit it below. Keep an arrangement under a
  name (`controlCenter.layouts`); switching away from one you never kept saves it as "Previous" first. The panel
  styles are picture cards too, and `qs ipc call controlcenter layout <name>` switches layout.
- Windows: the maximise button (title bar, a double click on it, or an app's own button) floats a tiled window,
  centred, and fills the screen with a floating one, back on the next click; Window Look → Maximise button can make
  it always fill the screen. Drag a floating window to the left or right screen edge to fill that half, into a
  corner for that quarter, or to the top edge to maximise it, with an outline of where it will land
  (Windows → Snap to screen edges). Chrome's own maximise button works on a floating window, and a Chrome window
  dragged by its tab snaps too. A maximised floating window keeps the screen-edge gap, like a tiled one.
- Windows: new windows can open floating instead of tiled: the Control Center's Floating tile, a Floating
  windows menu bar item, or Windows → Open new windows floating.
- Menu bar: right-click empty space for a menu: Mission Control, a screenshot, the shortcut list, Do Not
  Disturb, Caffeine, your own actions (Settings > Actions, place "Menu bar right-click"), Show seconds, dock
  auto-hide, and the menu bar, dock and style settings.
- Displays: layouts are saved by monitor (make, model, serial) instead of port name, so they follow a monitor to
  any port (settings format 7 renames the old keys). Presets: save, apply, rename, delete, default, and an opt-in
  auto-switch when exactly a preset's screens are connected (with Undo). Identify, a Super+P display switcher, the
  `displays` IPC target, and the page updates when a screen is plugged or unplugged. Apply refuses overlapping
  screens or none left on. See `docs/decisions/0003-monitor-identity.md`.
- Actions: one list of every action the desktop offers, used by Spotlight, bar clicks, hot corners and the Control
  Center. Settings → Actions makes your own buttons and toggles (a command, app, snippet, link or a chain), tests
  them and shows which ask for an admin password; toggles show their real state. A failing action shows a
  notification and every run is logged in `~/.local/state/hyprism/actions.log`. Your launcher actions move there by
  themselves. Keyboard Shortcuts → Your shortcuts gives any action a key, with a clash check and Reassign.
  `qs ipc call actions run|toggle|list`.
- Control Center: your own actions as small tiles (Settings → Actions → Control Center), a Displays row in the
  Screen card that opens the display switcher, and an Essentials starting layout in Settings → Control Center.
  An action can show only while a display preset can be applied (`when: { preset: "<id>" }`), and a preset
  action runs it with the keep-or-revert countdown.
- Alt+Tab window switcher: the open windows, most recently used first; let go of Alt to switch.
- Restore points (Settings → About → Backups, `settings-snapshot`): a copy of `settings.json` at every start and
  before a display, shortcut or action change, the newest 10 kept; restore, export and import.
- System panel → Desktop health, shown only when a service failed or the Hyprland config has errors.
- Video wallpapers: .mp4, .webm, .mkv and .mov files in the wallpaper folders play with `mpvpaper` (new package,
  with `ffmpeg`) over a still frame that the lock screen, colours from the wallpaper and Settings use. Hardware
  decoding on the iGPU without waking a hybrid laptop's NVIDIA card. A playing video about doubles idle power even
  behind windows, so it pauses behind fullscreen windows (or any window) and on battery; Settings → Wallpaper →
  Video wallpapers. Measurements: `docs/research/live-wallpapers.md`.
- Settings → Wallpaper, redesigned: the wallpaper shown now on top (Next, Pause/Play for a video, Show in Files, why a
  video is paused); the library filters by All, Pictures, Videos or Themes and by name, tiles fill the row, hover a
  tile to use it on the lock screen or show it in Files; it rescans whenever the page opens (or Rescan) and names
  files in the folders it can't use. Folders show what they hold and open in Files. `qs ipc call wallpaper playPause`.
- File pickers (zenity and the GTK portal's Open/Save) float centred, so Browse… opens over Settings, not behind it.
- Menu bar item "Updates" (on by default, beside the tray): how many system packages, AUR and Flatpak updates
  and Hyprism changes are waiting, hidden when none are. Click runs the whole update in a terminal; right-click
  looks again. Checks hourly with `checkupdates` (Arch, new package `pacman-contrib`) or `dnf check-update`.
  `./install.sh update` now updates Flatpak apps too.
- Update channels: stable (branch `main`) and dev (branch `develop`, newest work first). `./install.sh channel dev`
  or Settings → About → Channel switches and updates. Settings → About says when Hyprism has new changes, lists them,
  and puts a dot on About in the sidebar.
- Window Look: border styles Neon (accent with a glow), Mono, Sunset, Ocean and your own two or three colours, each with a
  live preview; an angle for frames of several colours and an explicit "Turn the colours" switch (a saved turning
  rainbow keeps turning). Title bars follow the theme (surface, text, type, height from its density, dimmer titles and
  buttons on unfocused windows), with a size, button side and title alignment of your own.
- Control Center, rearranged: large tiles (Wi-Fi, Bluetooth), a Screen card (brightness and DDC monitors, hidden when
  nothing can be dimmed) and a Sound card (output and microphone) with thick sliders, a grid of same-size small
  buttons (Focus, Night Light, Caffeine, Record, Screenshot ...), media, power mode, and a footer with the battery,
  Arrange, Settings, Lock and Power. Any tile can be large or small: Settings → Control Center drags it between the
  two, reorders and hides sections (Screen and Sound separately), tiles and sliders, beside a live preview of the panel. `controlCenter.sliders`
  (the Sound card's rows) is new; `controlCenter.shortcuts` is gone (its buttons are small tiles now).
- Notifications: six popup styles (card, bubble, line, block, tag, compact) and six places, each picked from a
  drawing in Settings; a test notification (Settings, or `qs ipc call notifications test` / `testAs low|critical`)
  sent through the shell's own server; time on screen and sound per urgency; popups on screen at once; group by app
  (popups and history); app icons on or off; Do Not Disturb on a daily schedule (Focus ends it early).

- Desktop v3: three themes, one bar layout, one popup framework.
  - Themes: Pebble (calm, the default for new installs), Poster (loud) and Monolith (terminal). Theme token
    `shape.density` (`compact`, `regular`, `roomy`) scales spacing; `hypr.frame` (`accent`, `gradient`, `rainbow`) names the window frame.
  - Bar: one layout for every theme (`bar.layout`, empty = the theme's own); presets are "Start from" buttons;
    per-screen items in `bar.monitors`. New readings: per-core CPU, frequency, load, swap, disk I/O, shared GPU
    memory, dGPU state (a sleeping card is never woken), battery watts.
  - Popups: `Shift+F6` moves the keyboard to the dock. Panels open on the monitor of the item you clicked.
  - Weather: several saved places (Settings → Weather: search, add, rename, reorder, remove; the first is the
    default), a chip per place in the panel, a cache, an offline and stale state. Open-Meteo, no key.
  - System panel: real CPU, memory, GPU (iGPU and dGPU), storage, network and processes.
  - Screenshots: `Print` opens a capture bar (area, window, screen, delay, record with sound); new Settings →
    Screenshots page (after-capture action, folder, delay, notification, recording sound and folder). grim, slurp and
    Satty stay; Flameshot is not used because its single overlay window misbehaves with mixed scaling such as 1.2 + 1.0.
  - Window border colour (Settings → Window Look): Theme's, Accent, Gradient or Rainbow. Rainbow turns only with
    animations Full, power mode not Silent and on AC unless allowed on battery.
  - The launcher opens at the mouse pointer by default (Settings → Search & Launcher → Open). Default terminal in
    Settings → Default Apps.

- Bar item flyouts: volume, network, Bluetooth, brightness and media open a small panel with that one Control
  Center section; battery and power profile open a battery flyout (charge, draw, time left on battery, CPU
  temperature, fans, Silent / Balanced / Performance, Caffeine). The `status` item opens the flyout of the icon
  clicked. `panel:volume` (and network, bluetooth, brightness, media, battery) is a new click action;
  `qs ipc call flyout toggle <name>`.
- Keyboard everywhere in the panels: Escape closes every panel, menus (utility, tray, keyboard layout, dropdown
  lists) follow Up / Down / Home / End / Enter, notification cards take focus (Enter opens, Delete dismisses).
- Panels taller than the screen scroll inside their frame with a scroll bar and a fade at the cut edge
  (Calendar's "Coming up" no longer runs under the dock). Mission Control closes on a click on empty space.
- The notification history is kept in `~/.local/state/hyprism/notifications.json` and survives a shell restart.

- Full or base setup: the first install asks; `--profile full|base` changes it. Full adds the themed apps and
  login screen; base sets up only the desktop and keeps your own apps and login screen.
- Everyday apps that follow the theme (GTK4/libadwaita): Nautilus replaces Dolphin, plus Text Editor, Loupe,
  Papers, File Roller, Celluloid, Amberol, Calculator, Disks, Baobab and Resources. Settings' file pickers use zenity.
- Module `greeter` (opt-in): greetd + ReGreet login screen in the theme's colours, KDE Wallet unlocked at login.
- KDE apps follow the theme too: ThemeSync writes a Hyprism KDE colour scheme, picked in Hyprland only.

- `./install.sh update` restarts the shell after a pull, so new QML and moved fonts load at once (a running
  shell kept the old font files open and drew garbled text).
- `screenshot pin` (`Super+Ctrl+S`, and the menu): keep a picked area floating on top of the screen; drag, zoom, copy, close. `Pins.qml` shows them.
- `monswitch inputs` and `monswitch setup`: find a monitor's inputs over DDC instead of typing codes; Settings → Shared Monitor uses the same list.
- Sleep times that fit the computer: `idle.sleepOnPowerMin` (sleep when plugged in, default never) next to `idle.sleepMin` (on battery); the new `idle-sleep` script decides at the moment the listener fires. A desktop no longer sleeps by itself.
- Laptop module step `20-charge-limit.sh`: stop charging at 80% where the kernel allows it; the doctor shows the current limit.
- `./install.sh` sets default apps (folders, links, text, images, PDF) only where none is set (`--only defaults`).
- `tests/performance.sh`: a CPU, memory and helper-process budget for an idle shell; `tests/update-test.sh` now tests rollback.
- Documentation for newcomers: `docs/install.md`, `docs/how-to.md`, `docs/troubleshooting.md`, `docs/modules.md`, a docs index, and `tests/docs.sh`, which fails on a broken link, path or `./install.sh` command in the docs.
- Keys only for hardware that exists (brightness, keyboard backlight, power mode, shared monitor); `tests/keybinds.sh`
  fails on a key bound twice. The terminal key follows `apps.terminal` in settings.json.
- Settings → Displays → Advanced (adaptive sync, highest refresh rate, X11 sharpness, auto HDR, content type) and
  touchpad options in Settings → Keyboard & Touchpad (pause while typing, click method, scroll speed, middle click, drag lock).
- Full audit, roadmap and feature matrix (`docs/audit/`, `docs/research/`)
- Conventions (`docs/CONVENTIONS.md`)
- `LICENSE` (MIT), `CONTRIBUTING.md`, `VERSION`, this changelog

- The launcher's Actions mode is now the menu: grouped headings (Appearance, Screens & capture, Network & sound,
  System, Power) when nothing is typed. New actions: a theme per theme folder, light/dark, bar layouts,
  screen recording, Wi-Fi, Bluetooth and sound, Displays, Night Light, Do Not Disturb, keyboard shortcuts,
  Update, doctor, power menu, Welcome.
- First-run Welcome panel (`Welcome.qml`, `qs ipc call welcome open`) replaces the one-time notification.

- Hardware detection: `./install.sh detect` writes `~/.config/hyprism/hardware.toml` (form factor, graphics
  cards, screens, battery, touch, radios, known devices). Correct a wrong guess under `[override]`.
- Modules (`modules/<name>/`): `laptop`, `nvidia`, `nvidia-hybrid`, `asus`, `tablet`, `ddc-monitor`, `logitech`,
  `hibernate` (opt-in) and `quirk-flow-x13`. Each switches on when its hardware is found;
  `./install.sh modules` lists them, `--with` / `--without` override.
- Migrations (`migrations/`), `./install.sh rollback`, `./install.sh backups`, and a log of every run in
  `~/.local/state/hyprism/logs/`.
- `./install.sh uninstall` also undoes the system files and services it changed (kept in a manifest), and moves
  your generated settings aside instead of leaving them.
- `tests/nested.sh`: a test desktop in a window, from this checkout, kept apart from your real session.
- `tests/detect.sh` (seven made-up computers), `tests/format.sh` (shfmt + shellcheck for every shell file).
- A firewall step (`./install.sh --only firewall`): when none is active it asks, then turns on ufw (Arch) or
  firewalld (Fedora), blocking incoming connections. The doctor notes when there is none.
- `tests/update-test.sh` and a CI job `update`: install release 1.1.0, then update to this code, and check the
  migrations ran once, no link is dead and the doctor is clean.

- Optional modules, each on only when you ask (`./install.sh --with NAME`): `dev` (mise for Node / PHP / Python
  versions, Docker), `gaming` (Steam, GameMode, MangoHud) and `ai` (Ollama, with the CUDA build and the NVIDIA
  container toolkit where there is an NVIDIA card). Each module's README is its guide.

- The theme reaches Qt apps (`qt6ct`), btop (`btop` theme "hyprism") and the starship prompt
  (`~/.config/hyprism/starship.toml`, a copy of the repo file with the theme's palette).
- Accessibility: the shared controls (toggle, choice, chip, buttons, slider, dropdown, text field, bar
  items, notification card) carry screen-reader roles and names. `Super+F6` moves the keyboard to the bar
  (arrows or Tab, Enter or Space to open, Esc to leave); `tests/accessibility.sh` guards it.

- The doctor also checks the hardware file (and notices when the hardware changed), sound, network, the desktop
  portal, the keyring, the password-prompt helper and the shell, each with the command that fixes it. The
  container test breaks six things on purpose and checks each is reported with a fix.
- Optional "Colours from the wallpaper" (Settings → Wallpaper, off by default): the accents follow your own
  picture at 3:1 contrast, and the theme's own come back when it is off (`wallpaper-colours`, `docs/THEMES.md`).
- `docs/settings-reference.md`: every setting, its type, default and meaning, generated by
  `tests/settings-reference.py`; CI fails when it is out of date.

### Changed

- Lumen's own launcher is Spotlight (theme.json `launcher.style`, new: a theme can name a launcher style as its own).
- Every launcher style opens on suggestions: Spotlight shows your apps as a row of icons and the quick actions until
  you type, Terminal its recent items and quick actions (Launchpad stays the apps screen). Frequently used apps rank
  the ones you launched lately first among similar counts.
- Launcher: a selected app icon (suggestions, Apps) is a soft tint instead of a solid block, and the clipboard
  inside Spotlight lists plain rows on the sheet instead of a box per entry.
- Unit converters show a short answer ("3.11 mi", 2 decimals) with the exact value beside it; Enter still copies
  the exact one.
- Pebble is redesigned as **Lumen**, the new default: frosted glass panels over Hyprland blur, a soft field of
  coloured light as the wallpaper, larger rounded corners, Inter, one clear blue, a slim glass bar with the date and
  time on the right, a glass dock whose icons grow, spring motion and the round-button power menu. Light first, with a
  dark half. Saved `pebble` settings move to `lumen` on their own.
- The earlier audits moved to `docs/history/audit/`; `docs/ROADMAP.md` is the current plan.
- Supported systems are stated plainly: Arch, CachyOS, EndeavourOS and Fedora 44+, on x86_64. Manjaro and other
  processors now install with a warning that they are untested, instead of being listed as supported.
- Dock (floating and in the menu bar): open apps and windows are ordered by workspace, then as they opened, and
  can be dragged into an order of your own (kept for the session, shared by both docks). The dock in the menu bar
  gets the right-click menu the floating one has: its windows, New window, Minimise / Restore, Pin, Quit.
- Mission Control: workspaces (named so, not "desktops") along the top, grouped by screen under each screen's
  name, each at its screen's shape, free of the glass bar, ending in a "New workspace" tile. A Settings page
  (Mission Control): every screen or just this one, click to go or to see the windows first, the New tile on or
  off, picture size.
- The shell uses about 60 MB less memory at idle: the launcher and the welcome build their lists only while
  shown.
- Caps Lock's notice comes from a key bind instead of a check every half second.
- Clipboard history is capped at 256 MB in all (oldest go first) and skips single items over 20 MB.
- The charge limit on laptops other than ASUS asks for the admin password (pkexec) once and keeps the limit
  after a reboot; a refusal shows why.
- `./install.sh update`: an untracked file in the repo no longer stops the pull, and a copy with commits the channel
  doesn't have is reported at the end instead of stopping the update.
- Power modes are named Silent, Balanced and Performance everywhere in Settings.
- The power-profile item opens the battery flyout instead of cycling blind; the power modes read Silent, Balanced,
  Performance (the asusctl id stays `quiet`). The battery item opens its flyout instead of Settings → Power; the
  media item's click opens the player (middle-click pauses or plays).
- One shared piece each for the popup frame and depth (`CursorPopup`, `PopupDepth`, now also on tray menus and
  dropdowns), menus (`MenuList`, `MenuRow`) and full-screen sheets (`Overlay`: power menu, cheat sheet, welcome).

- On Arch, packages the setup needs are marked as explicitly installed, so removing another desktop (KDE) can't
  take them along as its dependencies (ddcutil, iio-sensor-proxy, libqalculate did).
- `tests/hypr-config.sh` says "skipped" when Hyprland 0.57's `--verify-config` crashes, and checks the running
  session's config with `hyprctl configerrors` instead of failing every profile.
- The launcher is split into `Launcher*.qml` parts, and nearly every click target in the shell now has an accessible name and role; `tests/accessibility.sh` lists the rest.

- One name: the GTK colours file is `hyprism.css` (was `linux-setup.css`) and the bundled fonts folder is
  `fonts/hyprism/`; migration 0003 removes the old files, and 0005 the old import that shared a line in `gtk.css`
  (GTK apps warned about the missing file).
- Settings → App Rules: the button for the built-in rules says it opens a read-only file.

- Layouts switch with `Super+Ctrl+Space` only by default (no more Alt+Shift, which started the screenshot key);
  `Super+Shift+S` no longer takes a screenshot (`Alt+Shift+S` and `Print` do).

- Every script is formatted with `shfmt -i 4 -ci`
- Finished process notes moved to `docs/history/`

- `install.sh` is a short entry point over `lib/*.sh`. A run that hits a problem ends non-zero with a summary;
  a dry run lists the questions it would ask.
- Themes are folders (`themes/<id>/theme.json` + wallpaper). Copy `_template`, edit one file, `theme <id>`: no
  code changes. Yours go in `~/.config/hyprism/themes/`. Terminal colours come from the theme file. The contrast
  test also covers accents, status colours, bar text and the terminal palette. See `docs/THEMES.md`.
- A system-info bar item (`sysinfo`): pick any of 25 readings, their order, compact or detailed, levels per
  reading, "only above", and a trend in the tooltip. One `metrics` program feeds it, found by kind of device.
- Bar items can live in their own folder (`bar/items/<id>/`) and every item has its own settings in
  `settings.json` (`bar.items.<id>`): enabled, icon, format, click, right-click, scroll, tooltip, warn, critical.
  See `docs/bar.md`.
- Reactor (acid yellow and orange) is the default theme. Your own choice is kept.
- Hyprland reads the detected hardware (`modules/hardware.lua`): the laptop panel, touch mapping and
  workspace-per-screen rules no longer name `eDP-1` or `HDMI-A-1`.
- Module steps run inside the installer, so `--dry-run` shows each command they would run.
- The lid rule is `/etc/systemd/logind.conf.d/50-hyprism-lid.conf` and only laptops get it.
- Bluetooth is enabled only where there is an adapter.
- AUR packages, COPR repos and RPM Fusion are named and asked about before they are trusted (answered yes
  under `--yes`).
- The extra Hyprland plugins (title-bar buttons) are no longer downloaded and built at login. Login only loads
  what is built; `./install.sh update` runs `hypr-plugins build`, which builds the newest hyprland-plugins release
  for the running Hyprland (the same 0.X series when the patch release has no tag yet). No version is hard-coded.
- Autostart finds the polkit agent on Arch and Fedora, and unlocks KWallet or starts GNOME Keyring, whichever
  is installed.
- State moved from `~/.local/state/linux-setup` to `~/.local/state/hyprism` (migration 0001).
- README pictures retaken from the current code (`tests/screenshots.sh`): all seven themes in dark and light, plus the welcome panel, menu, system panel, bar system-info item and notification centre.

### Fixed

- Hyprland no longer crashes on waking from a long sleep with an external monitor (crashes 2026-11-25 and 26):
  with an external attached, screens-off now turns the laptop panel dark by backlight and keeps it on, so a monitor
  that drops out while off (its auto input scan or deep sleep) can no longer take the panel's CRTC (new
  `scripts/screens`; aquamarine issues 429 and 466).
- A theme's wallpaper could stay unset on first start: two renders of the same picture shared one temporary file.
- Hyprland crashing after a long sleep with an external monitor is now traceable: `hypr-crashlog` notes which CRTC
  drives each screen at every sleep and wake (a swapped pair fails to restore; aquamarine issue 429), and
  troubleshooting.md says how to avoid it until aquamarine fixes it.
- The lock screen's media widget showed "Sample Text": playerctl's `{{ }}` format is hyprlang syntax.
- The lock clock drew Archivo Black (Poster) as regular Archivo: Pango read the family name as a weight.
- Changing theme and mode quickly could leave the older wallpaper: a slow first render finished last and won.
- Settings search matched no pages and the Language page's layout list failed (`flatMap` is missing in
  Quickshell's JavaScript).
- Settings: cursor size is a choice of four sizes; sliders on Keyboard & Touchpad and Night Light lost their stray
  icons; Terminal is grouped as Ghostty, Cursor and fish shell; the OSD settings sit with their preview.
- A tiled Chrome no longer turns floating when another window opens beside it: an app's own maximise request
  moves the window only right after a click, tap or pen touch (the minimize plugin; `hypr-plugins` rebuilds it).
- The terminal greeting setting works on CachyOS, whose config.fish redefined the greeting after ours.
- Control Center: Wi-Fi, Bluetooth, Airplane, Touchscreen and On-screen keyboard tiles show only where that
  hardware (or squeekboard) is; the on-screen keyboard's tile shows squeekboard's real state; the touchscreen tile
  reads Hyprland's setting at start; the bar menu ticks your own toggles that are on.
- Reduced motion: Launchpad's icons no longer grow and bounce in; they appear.
- Control Center small tiles share one label size (a long name used to shrink on its own).
- NVIDIA sleep on Fedora: the step no longer picks the older drivers' setup because akmods hasn't built the driver
  yet; it waits, and the next `./install.sh` after a reboot sets it up. The doctor says when it is still missing.
- The NVIDIA driver step on Arch could end the install with no message when no kernel's headers name could be
  read (no `/usr/lib/modules`, or an unreadable `pkgbase`); it now falls back to `linux-headers`.
- `./install.sh uninstall` puts back every backup, not only the newest: where a file was backed up more than once,
  your own copy from before Hyprism is the one that comes back. CI now also tests the update from 1.1.0 on Fedora,
  and that the update keeps what you set in `settings.json`.
- NVIDIA on plain Arch and Fedora: cards older than Turing (GTX 10 and before) now get the 580xx driver branch they
  need, instead of a driver that no longer runs them. On Arch the kernel headers match every installed kernel
  (`linux-lts`, `linux-zen`, ...), not only `linux`.
- `hyprism doctor` no longer says the hardware changed each time a screen is plugged in or a dock is attached.
  `nv` without a hardware file uses the NVIDIA variables only where NVIDIA's driver is loaded. `bootstrap.sh` runs
  nothing if its download is cut short.
- A module that is no longer on (its hardware is gone, or `--without NAME`) now has its links removed at the next
  install or update, so its settings (for example `nvidia-hybrid`'s GPU choice) stop applying. Before, they stayed
  until a full uninstall.
- Uninstall after the themed login screen (`greeter`) now switches greetd off and your old login screen back on;
  before, greetd stayed on with its default text login. A file Hyprism wrote in `/etc` and later changed is now
  removed by uninstall, instead of being put back as if it had been yours.
- Hardware detection: on a hybrid laptop whose NVIDIA card is a "3D controller" (no `boot_vga`) and comes after the
  built-in graphics, the laptop screen was lost and NVIDIA taken as the main card, so `nvidia-hybrid` stayed off.
  `--with` / `--without` now also stick for modules with a hyphen in the name (`nvidia-hybrid`, `ddc-monitor`,
  `quirk-flow-x13`).
- Mission Control: "New workspace" now goes there. Closing the overview refocused the last window, which pulled
  Hyprland back to that window's desktop.
- The CI config check now verifies every machine profile: `hl.timer` crashed `--verify-config`, so each profile
  was skipped as "Hyprland's own crash".
- Search: a calculator, file or time-zone lookup still busy with an older query runs again with the newest one
  (it showed stale results); file search matches the text literally; "2,5 km in m" reads the comma as a decimal;
  "time in Amsterdam" works (zone.tab); the launch counts no longer grow forever.
- Launchpad: renaming a folder and then closing it keeps the new name.
- Quick Look opens files with `#` or `%` in the name, also from `file://` links.
- Displays: Apply keeps the settings of screens that aren't plugged in (a dock's); they come back at "auto".
- Settings that reach Lua: control characters and empty values no longer break the file; a display entry
  that isn't a table is refused; idle times are whole minutes and never round down to "off".
- Install: a failing step or migration stops instead of being marked done.
- Popups: closing one right after opening it (a quick double press) no longer opens it after all.
- Banners stay hidden until every screen share has stopped, not just the first.
- Phone: files sent while another send is running wait their turn instead of being dropped; without `jq` it
  says the phone link isn't fully installed.
- settings.json: one bad entry in a list (a place, a shortcut, a Focus mode) is dropped alone instead of
  resetting the whole list; an older `settings.json.broken` is never overwritten.
- Install: asks to upgrade first when the package lists are over a day old; questions read the terminal even
  under `curl … | bash` and answer "no" when there is none; a module detect error is shown; fuzzel's folder is
  created before its theme is copied.

### Removed

- Themes Atlas, Console, Glass and Reactor, the Theme Builder and "Save as a theme". Old ids map on their own
  (glass to Pebble, atlas to Poster, console and reactor to Monolith; `Config.qml` `renamedThemes`); migration 0006
  removes their links. Per-theme Adjust and a theme folder of your own still work.
- `StatusGlyph.qml` (unused); the private menu rows of UtilityMenu, TrayMenu, Keyboard and WindowMenu (replaced by
  `MenuRow` / `PillButton`).

- The emoji picker's use of KDE Plasma's emoji file. It reads Unicode's own list (package `unicode-emoji`).

- `hosts/` (computers picked by hostname). Replaced by detected modules; migration 0002 carries an existing
  install over.
- `--host` and `steps-done`. Not needed: nothing depends on the hostname any more.
- KDE Plasma guard and the login-screen preselect. Hyprism no longer keeps a KDE fallback.
- JuhRadial MX step for Logitech mice. Replaced by the `logitech` module (Solaar, in both distros' repos).
  An existing JuhRadial install keeps working until you remove it.
- The step that made the LTS kernel the boot default on one laptop (a workaround for a kernel bug). Nothing is
  undone on a computer where it already ran.
- Upgrading straight from before 1.1 (old whole-folder links). Update to 1.1 first.

## 1.1.0 (2026-11-06)

Seven themes with light and dark halves, modular bar and dock, Settings app with one settings file, installer with update, doctor and undo. See `docs/history/` for how it got here.

## 1.0 (2026-10-30)

First release: Quickshell glass shell, Control Center, launcher, tablet mode, installer.
