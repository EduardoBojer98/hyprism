# Redesign decisions

One entry per decision: options, recommendation, the owner's choice, what it implies, status.
Asked once; later sessions read this instead of asking again.

## D1. What happens to the menu bar's contents

The owner's live bar holds controls, workspaces, the dock (inside the bar), tray, sysinfo, locks, keyboard layout,
status, notifications, weather and clock. A centred island can't hold all of that, and the tray (an SNI host)
needs a permanent home.

| Option | For | Against |
|---|---|---|
| A. Island only. Tray, keyboard, locks move into the island's control-center widget; dock goes to its own edge | purest look, least chrome | tray apps lose one-click access; the dock leaves the bar |
| B. **Island + optional side "satellites"** on the same top surface: left = workspaces, right = tray + status. Each satellite is a mod (on/off, contents) | keeps daily tools one click away; still one surface and one state machine; satellites can be switched off for pure island | more layout work; must stay visually subordinate to the island |
| C. Keep the classic bar as a mod, island as default | zero loss | keeps the old bar architecture alive, the thing the brief wants gone |

**Recommendation: B.** It replaces the bar's *experience* without dropping the tray, workspaces or dock, and the
satellites are part of the island surface, not a second bar. The dock moves out of the bar to the bottom edge.
Bar item folders' data code is reused by island indicators; the bar's edge / vertical / segmented variants go.

**Owner's choice (2026-12-10):** B, island + satellites. **Status:** decided.

## D2. Poster and Monolith looks

Their identity lives in style enums (bento / HUD Control Center, ASCII and numeral OSD, block power menu,
boot-style lock screen, reticle focus, inverse selection, bracket decor). Monolith was the owner's live theme for
a while and had several design rounds.

| Option | For | Against |
|---|---|---|
| A. **Drop all variant branches**; one implementation per component. Their *values* (sharp radius, mono font, high contrast, hard shadows) survive as presets | leanest code, one identity, the brief's goal | the HUD / ASCII looks are gone |
| B. Keep a few as style mods (e.g. OSD style, focus style, Control Center layout) | keeps loved details | every kept enum is a second implementation to maintain and test |
| C. Keep everything as mods | nothing lost | the three themes survive under another name |

**Recommendation: A**, with presets "Sharp", "High Contrast" and a "Terminal" mod set (mono font, square corners,
hard shadow, high-contrast palette) carrying Monolith's and Poster's spirit through values, not code.

**Owner's choice (2026-12-10):** A, drop the branches, keep the spirit as presets. **Status:** decided.

## D3. Where the work lands

`develop` is stow-linked into `~`: each commit there is live on the owner's desktop, and a half-built island
would replace the working bar.

| Option | For | Against |
|---|---|---|
| A. **`redesign` branch in a worktree**, test in `tests/nested.sh`, merge to develop at milestones (island usable, mods usable, migration done) | the live desktop keeps working; reviewable milestones | merges from develop if it moves meanwhile |
| B. Commit to develop behind a setting (island off by default) | one branch | half-done code goes live; old and new run side by side |

**Recommendation: A.** Overrides the standing "commit to develop" rule for this program only.

**Owner's choice (2026-12-10):** A, `redesign` branch in a worktree. **Status:** decided.

## D4. Settings navigation

Today: 13 groups, 42 pages, all for features that exist. The brief proposes a full restructure.

| Option | For | Against |
|---|---|---|
| A. **Replace the Appearance group with "Appearance & Mods"** (Overview, Colours, Transparency & Blur, Shapes & Spacing, Type, Shadows & Effects, Motion, Presets), **add a "Dynamic Island" group**, add Customization (My Mods, Import/Export, Reset) to System; other groups stay | small, safe; page ids and `qs ipc call settings open <page>` keep working | navigation is not fully the brief's layout |
| B. Brief's full structure (Appearance / Island / Desktop / System / Customization) | matches the brief | moves 42 pages; breaks deep links and muscle memory for little gain |

**Recommendation: A.**

**Owner's choice (2026-12-10):** neither as offered: "redo the whole settings app so it works nicely".
The Settings app gets a full redesign (navigation, layout, page design, live previews), not only a new
Appearance group. Constraint kept: page ids and `qs ipc call settings open <page>` keep working through an alias
map, and no page is dropped for a feature that exists. The new layout is shown as a prototype at checkpoint 6
before pages move. **Status:** decided; design pending (phase 2/7).

## Decided without asking (routine engineering)

| Decision | Choice | Why |
|---|---|---|
| Persistence | `appearance.mods` in settings.json, validated by one schema file; presets as JSON in `~/.config/hyprism/presets/` (shipped ones in the repo) | one source of truth, file-watch live reload, export = copy a file |
| Base design | Lumen's tokens (glass, rounded, one blue, spring) become the default design | closest to the brief's glass / premium direction; it is the live theme |
| Light / dark | kept as a mod (`mode`), both halves in the one design | already works and is migrated |
| Island implementation | one fixed layer surface per screen + `mask: Region` + `HyprlandFocusGrab` | see REDESIGN_PROGRESS constraints; Dock.qml proves the pattern |
| Prototype medium | real QML in the test desktop, screenshots and recordings shown at checkpoints | animation quality and cost can only be judged in Qt |
| CLI | `hyprism appearance|mods|island …` dispatched by the `hyprism` wrapper to a new script; everything else still goes to install.sh; `theme NAME` prints a deprecation note and applies the matching preset | no broken commands |
| Personal calendar events | not supported (no CalDAV source); the widget says so | no fake data |

## Phase 2 decisions made while the owner was away (2026-12-10)

The owner asked for autonomous work, a charcoal / black / emerald direction and attached reference images.
**The images did not arrive in the session** (no attachment was present), so these choices follow the written
direction only. Revisit them against the images at the checkpoint.

| # | Decision | Alternatives | Chosen, and why |
|---|---|---|---|
| D5 | Island surface | follow light/dark mode; always dark | **Always dark smoked glass** (`Theme.islandGround`, alpha 0.84, a breath of green): one recognizable object on any wallpaper, content contrast stays fixed. Alpha stays above the 0.5 blur floor. |
| D6 | Where the emerald lives | hardcode in island; a mod default | **In the base design's palette** (Lumen's theme.json: light `#0a7049`, dark `#3fd69a`, accent2 teal). The island reads `Theme.islandAccent` (the dark-half accent), so the per-theme accent adjustment (today's Mods layer) still overrides it. Light value darkened to pass the 4.5:1 lint on raised surfaces. |
| D7 | Green dosage | green surfaces / glows; accent only | **Accent only**: today's date, the live dot, audio bars, holiday dots, workspace number, a faint wash from the top of open views (`islandGlow`, 11%). Satellite icons are ink, not accent. |
| D8 | How to switch views while expanded | tab strip; back button; shared chips | **Shared chips**: the time sits as a small chip in the player, the cover as a chip beside the calendar; clicking one morphs into its view. No extra chrome, and the shared elements become the navigation. |
| D9 | Collapsed composition | everything; minimal | `[cover · title · audio bars │ date · time]`, the media half only while a player exists; hairline separator instead of a gap. |
| D10 | Fade timing implementation | QML Behavior with bound delays; explicit animations | **Explicit animations + timers** (IslandPart, collapsed content): a Behavior read the bound delay before it updated, so content lingered or returned early (seen in the recording). |
| D11 | Personal events | hide silently; say so | **Say so**, one faint line under the calendar: "Personal calendars aren't supported yet". |
| D12 | Island shape (owner's reference image + k4 screenshots, 2026-12-10) | floating smoked-glass pill; notch | **Black notch** hanging from the top edge, concave ears into the edge, rounded below; no rim or glow. Collapsed: `[cover ≋ │ time │ newest unread notification or date]` with equal wings so the time stays centred. Replaces D5's smoked glass and D9's composition (title moves to the player). |
| D13 | Side pills | floating pills; same notch | **Same notch** (shared `Notch` shape in Island.qml): workspaces and status hang from the top edge at each end, black, with ears, so the top edge reads as one family. |
| D14 | One theme (owner, 2026-12-10) | keep three; one | **Lumen only**, recoloured to the island's black/charcoal/emerald as its base (dark) half; the light half stays as `alt` so light mode is still offered. Poster and Monolith deleted (migration 0008, `renamedThemes`). Their code paths (sheet, prompt, block, reticle…) are inert and go in phase 8. Theme pickers hide while one theme exists. |
| D15 | One notification widget (owner) | bell in the pill + island text; one | **The island's right wing is the bell**: BarBell's states (Focus icon, DND, empty/full) plus the unread count; the satellite drops `notifications`; the centre drops from the island (`placement: "top"`). No summary text in the island: the banner already shows it, so the island doesn't grow. |
| D16 | "Don't expand if no need" (owner) | fixed wing floor; content width | **Content width**: no minimum wing; without a player the island is only `time · bell`. With a player the wings match so the time stays centred. |
| D17 | Panels under the top edge (owner) | float below the bar; hang from it | **Hang**: `CursorPopup.hangs` puts any panel opened under the top edge (control centre, weather, notifications, sensors, menus) at y=0 as the same black `Notch`, growing down on the island spring; its Glass steps aside (`Glass.hung`). |
| D18 | Media in the island (owner) | whenever a player exists; while playing | **While playing**, held 4 s past a pause or track change (`Theme.islandMediaHold`); the player view leaves `IslandState.views` too. |
| D19 | Launcher with the island (owner) | centred floating Spotlight; hang | **Hangs from the top edge** as one unified black sheet (split style off), opened by key or click; Launchpad and pointer placements unchanged. |
| D20 | Panels and the top edge (owner) | cover the pill; grow out of it | **Grow out of the bottom of their pill or the island** (`Anchor.edges` from Island.qml, `CursorPopup.seg/outline`): the pill stays in view, its bottom corners square off, concave fillets join the two. Applies to every panel opened under the top edge. |
| D21 | Panel width under a pill (owner) | own width; at least the pill | **At least the pill's width**, so pill and panel are one shape. |
| D22 | Settings and panels in dark (owner) | tinted glass; the bar's black | **The bar's black** (`Theme.glass/glassStrong = islandGround` in dark), no sheen. |
| D23 | Island, pills and dock colours (owner) | always the dark half; the active half | **Follow the theme**: the active half, the accent and its adjustments; light mode uses the light surface. |
| D24 | Themes in Settings (owner) | a gallery + "Adjust Lumen" + Reset; one look | **One look**: Appearance groups Mode, Colours, Shape, Text, Windows; no gallery, reset or `theme` command; custom accents are kept readable per half and the second colour follows the accent. Storage unchanged (`appearance.custom.lumen`). |
