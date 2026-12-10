# Redesign progress: unified design, Mods, Dynamic Island

Brief: one design system + Mods instead of Lumen / Poster / Monolith, a Dynamic Island in place of the menu bar,
a new Appearance / Island settings area, migration and a repository cleanup. Decisions: `REDESIGN_DECISIONS.md`.
This is a multi-session program. Nothing is marked done until it ran in `tests/nested.sh` and the test suite.

## Status

| Phase | Task | Status | Depends on | Tests |
|---|---|---|---|---|
| 1 | Repository audit, assessment, plan | done (2026-12-10) | – | – |
| 1 | Blocking decisions D1–D4 | done (2026-12-10) | – | – |
| 2 | Island prototype (collapsed → media → calendar → collapse), charcoal + emerald redesign | **ready for the owner's visual review** (2026-12-10); see `docs/redesign/SESSION_HANDOFF.md` | D1–D4, D5–D11 | real clicks + keys in nested.sh, recording, lint, no-hardcode, settings-coverage, tests/all.sh |
| 3 | Architecture doc: tokens, mods schema, presets, island state machine, widget API, migration | not started | 2 | – |
| 4 | Unified tokens + Mods engine + presets (Theme.qml fed by one design + mods) | not started | 3 | themes.py → mods test, no-hardcode.sh |
| 5 | Island foundation + prototype loop (media → calendar → outside click) | not started | 4 | nested.sh ipc + shots |
| 6 | Island widgets (10) on existing services | not started | 5 | per widget |
| 7 | Settings app full redesign (D4), incl. Appearance & Mods and Dynamic Island | not started | 4, 5 | settings-coverage.py |
| 8 | Migration (settings format 9 + migrations/0008), theme removal, cleanup | not started | 4–7 | update-test.sh, settings-roundtrip.sh |
| 9 | Test and polish: multi-monitor, scaling, reduced motion, update, rollback | not started | 8 | tests/all.sh |
| 10 | Docs, the repository cleanup report, final review | not started | 9 | docs.sh |

## Phase 1 assessment (2026-12-10)

### What exists, and what it means for the brief

- **Size:** `config/quickshell` is 316 files, ~33.5k lines of QML/JS. One settings file (`Config.qml` over
  `~/.config/quickshell/settings.json`, validated `set()`, format 8, in-QML migrations), plus shell migrations in
  `migrations/` and restore points (`settings-snapshot`). This is already "one persistence architecture"; keep it.
- **Themes are data, not code.** `themes/<id>/theme.json` (Lumen, Poster, Monolith) → `Themes.qml` (read, merge,
  validate, light/dark halves, per-theme adjustments) → `Theme.qml` (~150 design tokens every component reads) →
  `ThemeSync.qml` (Hyprland, hyprlock, GTK, Ghostty, wallpaper). No QML file branches on a theme *name*.
- **The real "three implementations" are style enums** in theme.json that components switch on:

  | Enum | Values | Read by |
  |---|---|---|
  | bar voice / ws / clock / decor / sep / segmented / fill | icons·mixed·words·caps, capsule…, plain·accent·display·block·split, brackets… | Bar, BarWs, BarWidget, clock item, Cheatsheet |
  | popup.layout | cards · bento · hud | ControlCenter |
  | popup.depth / decor / tiles / segments | soft·hard·glow·none, brackets·topline, solid·wash | PopupDepth, Dropdown, TrayMenu, Theme |
  | osd.style | bar · numeral · ascii | Osd, OsdCard, Settings > Notifications |
  | launcher style / select / prompt / labels | spotlight…, wash·inverse | Launcher, Choice, Toggle, Segmented, Thumb |
  | power.style, lock.scene, notify.kind | tiles·blocks·list, soft·blocks·boot, card… | PowerMenu, LockScreen, Notifications |
  | feel press / focus | scale·sink·shadow, ring·reticle | PressFeel, FocusRing |
  | material | solid · glass | Theme, Glass |

- **Mods already half-exist:** `appearance.custom[themeId]` is a validated override layer (accent, accent2,
  radius, gaps, border, font, size, motion, shadow, blur, bar/dock place). The Mods engine is this layer made
  global, widened to every token, and given presets.
- **Bar:** 29 item folders (`bar/items/<id>/Item.qml` + `defaults.json`), a bar editor, per-monitor layouts,
  any edge. Flyouts reuse Control Center modules through `PanelState` hosts: one implementation per topic.
  The island's expanded widgets can host the same modules.
- **Popups:** `CursorPopup` is the one popup framework. `Dock.qml` already uses the pattern the island needs:
  a fixed layer surface whose `mask: Region` follows an animated shape; `HyprlandFocusGrab` (DockMenu, Overlay,
  Mission Control) gives outside-click dismissal.
- **Services the island reuses** (no new background services needed):

  | Widget | Source | Gaps |
  |---|---|---|
  | Media | `Sys.player` (MPRIS), ControlCenterMedia | – |
  | Clock & calendar | Calendar.qml (month grid, holidays, observances, moon), Weather.qml | personal events: none (no CalDAV); show "not supported", never fake |
  | Sound | Sys sink/source/streams (Pipewire), ControlCenterSliders | per-app volume exists (`Sys.streams`) |
  | Network / Bluetooth | Sys (Quickshell Networking, Bluetooth), ControlCenterConnections | – |
  | Battery / power profile | Sys, Metrics, ControlCenterBattery, PowerMode | hidden on desktops |
  | Notifications | Notifications.qml server + NotificationCenter, DND / Focus | – |
  | System monitor | Metrics (on-demand `metrics watch`), Sensors.qml | GPU/temps only where present |
  | Workspaces | Quickshell.Hyprland, BarWs | – |
  | Brightness | Sys (brightnessctl), DDC monitors | – |

- **Duplicates the island will absorb later:** `Osd.qml` (volume/brightness pop-ups) and notification banners are
  the island's "temporary activity" previews. Consolidate in phase 6/8, behind settings, not before.
- **Reserve:** `Theme.reserve(side)` sets where every popup and banner keeps clear of the bar. The island's
  exclusive zone (collapsed height only) changes all of them; one place to change.
- **Blur floor:** glass keeps Hyprland blur only above the layer rule's `ignore_alpha 0.5` (modules/rules.lua).
  Transparency mods need a floor or a matching rule change; the schema records that limit.

### Theme dependencies outside QML

`themes/` (stowed to `~/.local/share/hyprism/themes`), `config/themes`, scripts `theme`, `theme-add`,
`theme-preview`, `theme-wallpaper` (draws each theme's wallpaper), `wallpaper-colours`, `lib/links.sh`,
`config/hypr` (look.lua, animations.lua, hyprlock-theme.conf read ThemeSync output), `packages/manifest.txt`
(breeze icons / cursors are Lumen's / Monolith's / Poster's), migrations 0003, 0006, 0007, tests `themes.py`,
`theme-targets.sh`, `screenshots.sh`, `shell-files.sh`, docs `THEMES.md`, `DESIGN.md`, `USER-GUIDE.md`,
`ARCHITECTURE.md`, `settings-reference.md`, README. `~/.config/hyprism/themes` is empty on the owner's machine:
no user-authored themes to migrate (other users may have some; the migration keeps them as a preset import).

### Retain / refactor / replace / remove

| Part | Verdict |
|---|---|
| Config.qml, settings.json, format migrations, snapshots, `migrations/` | retain |
| Theme.qml token layer | refactor: tokens fed by one design + mods instead of a theme |
| Themes.qml merge / validate / contrast / light-dark | refactor into the Mods engine (keep the validation) |
| `appearance.custom[id]` | replace by one `appearance.mods` (migrated) |
| ThemeSync | retain, reads the unified tokens |
| theme.json ×3, theme picker (ThemeCards, ThemeChoice, ThemeAdder, ThemePreview), `theme*` scripts | remove after migration; `theme` becomes a deprecation shim |
| Style enum branches | per decision D2 |
| Bar + 29 items + BarEditor | per decision D1 (items' data code reused by island indicators) |
| Control Center modules, PanelState, Flyouts | retain; island widgets host them |
| CursorPopup, Glass, PopupDepth | retain |
| Osd, notification banners | later merge into island previews (configurable) |
| WallpaperColours | refactor: full palette, per-colour lock |

### Engineering constraints for the island (to prove in the prototype)

1. One `PanelWindow` per screen (`Variants`), layer top, a fixed transparent size = the largest expanded bounds;
   never resize the layer surface per frame.
2. `mask: Region` follows the animated pill, so clicks beside it reach windows (as Dock.qml does).
3. Exclusive zone = collapsed height only; `Theme.reserve("top")` follows it.
4. Outside click: `HyprlandFocusGrab`, as Overlay / DockMenu. Escape and keyboard through the grab's focus.
5. Expand only on the screen that was clicked; temporary previews on the focused screen.
6. One state machine (`state` + `widget`), one geometry animation (width, height, radius) and per-widget
   content cross-fade; content `Loader`s inactive when hidden; no running animations at rest.

### Tooling notes

- `graphify` is not on PATH in this shell (`uv tool install graphifyy` to restore the project's graph rule).
- `develop` is stow-linked into `~`: every QML edit in this checkout applies to the live desktop (decision D3).

## Phase 2 status (2026-12-10, latest commits b91a022, 23da6cb)

Done and tested in the test desktop with real pointer clicks and key presses:
- collapsed island `[cover · title · audio bars │ date · time]`, hover plates, press feedback
- click media indicator → player; click the time chip → calendar (time grows, cover flies to a chip); click the
  cover chip → player; Left / Right step views; Escape and outside click collapse; clicking inside stays open
- satellites: your bar layout's items (workspaces left; tray, updates, status, bell right) in ink on smoked glass
- dock at the bottom edge; the island reserves the top
- emerald accent from the base palette (D6), all island timings and sizes are Theme tokens

Files: `Island.qml`, `IslandState.qml`, `IslandMedia.qml`, `IslandCalendar.qml`, `IslandPart.qml`,
`IslandButton.qml`, `Theme.qml` (island tokens, bar follows the island), `shell.qml` (Island instead of Bar),
`BarWs.qml` + launcher/controls items (accent/ink on the island), Lumen `theme.json` + `look.lua` (emerald).

Deliverables in `docs/redesign/`: `island-collapsed.png`, `island-media.png`, `island-calendar.png`,
`desktop-full-layout.png`, `island-sequence-collapsed-media-calendar-collapsed.mp4` (10 s, 60 fps).

**tests/all.sh (2026-12-10, on 23da6cb):** install-arch, install-fedora, update-arch, update-fedora, system: ok.
Lint job: fails only on shellcheck SC2337 (a rule new in the Arch container's shellcheck: `cmd | grep -q` under
pipefail) in 6 files this branch never touched (`hypr-plugins`, `tests/container-test.sh`, `performance.sh`,
`scripts.sh`, `shell-files.sh`). It fails on develop too; not caused by the redesign. Local `tests/lint.sh`
(this machine's shellcheck) passes.

Known problems: see SESSION_HANDOFF.md "Not working / open".

## Phase 2 notes (2026-12-10)

- HyprlandFocusGrab started in the same frame as the island's keyboard focus change is cleared at once by Hyprland; it starts 60 ms later (Island.qml).
- `sed -i` on a QML file stops qs's file watching (restart qs in the test session).
- Media test data: a generated silent track with a cover, played by VLC (real MPRIS) inside the test session.

## 2026-12-10, owner feedback round (D12–D19)

Notch-style island and pills, one theme (Lumen in black and emerald, Poster/Monolith removed, migration 0008),
one notification widget (the island's bell), compact island (player only while playing), every panel under the
top edge hangs from it on the island spring (CursorPopup `hangs`), the dock as the bottom notch, the launcher as
one black sheet from the top. Tested in tests/nested.sh with real clicks; lint, no-hardcode, settings-coverage and
themes pass. Live on develop. Open: the inert Poster/Monolith code paths (phase 8), OSD and power menu not
restyled beyond the palette, README screenshots of the theme halves are from before the recolour.
