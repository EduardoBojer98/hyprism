---
name: Themes
description: The look of Hyprism (Hyprland + Quickshell), the rules behind it and the tokens components use.
source: themes/<id>/theme.json (data), Themes.qml (reads the folders), Theme.qml (tokens), ThemeSync.qml (Hyprland, hyprlock, GTK, Ghostty, wallpaper), LockScreen.qml (lock layout)
default: lumen
---

# Design

## Idea

Hyprism has one look, Lumen. It is data in one file: typefaces, corners, shadows, panel motion, window frames, notification
style, lock screen, terminal palette and wallpaper. The layout is separate: Settings picks the bar's items and the dock's place.
You can add a look of your own as data only.

The design rules come from the installed design and animation skills (impeccable, emil-design-eng,
animate, choreograph, animation-performance, taste-skill app screens): colour marks state, tone steps
over ornament, one icon language, motion that confirms an action and never makes you wait.

## Anatomy of a theme (`themes/<id>/theme.json`)

| Part | Values |
|---|---|
| `colour` | ground, surface, raised, line, text, muted, faint, accent, onAccent, accent2, ok, warn, err |
| `font` | ui, display (clocks, big numbers), mono, size (body px), displayWeight |
| `shape` | radius, radiusSmall, line (panel border px), material: `solid` or `glass`, density: `compact`, `regular` or `roomy` (spacing in bars, panels and lists) |
| `bar` | fill (glass, surface, ground, ink, none), sepStyle (line, slash, pip), voice (icons, words, mixed, caps), mono, ws (dots, capsule, filled, text, numbers, blocks, squares, tabs, reticle), clock (plain, accent, display, block, split), start / center / end items |
| `dock` | edge (its own place: bottom, left or right), shape (pill, tile, block), hover (lift, grow, plate, magnify: icons swell toward the pointer and push their neighbours aside), mark (line, dot, bar), fill |
| `popup` | depth: soft (blurred shadow), hard (offset block), glow (accent haze), none (frame only); decor: brackets, topline, in decorColour (accent or accent2); tiles: solid or wash (Control Center tiles that are on) |
| `motion` | enter / exit ms, curve (cubic bezier), travel px out of the trigger's side, start scale, press scale |
| `launcher`, `notify` | placement, view (home = suggestions first), header (query set large), select (wash or inverse), prompt; corner, kind |
| `hypr` | gaps, border, rounding, active/inactive frame colours, shadow, blur, window motion preset, frame: `accent`, `gradient` or `rainbow` |
| `lock`, `term`, `wall` | lock screen style (horizon, tiles, column), Ghostty palette, `theme-wallpaper` design |

`Theme.qml` turns the active theme plus Settings (bar items; dock edge and size;
animation level) into tokens. No component knows which theme is on.

## Lumen

| Part | Dark (default) | Light |
|---|---|---|
| Ground / surface / raised | `#0a0a0b` / `#141416` / `#1c1c1e` | in `alt` in `theme.json` |
| Text / accent / second accent | `#f5f5f7` / `#3fd69a` / `#5fcfe0` | in `alt` in `theme.json` |

- Type: Inter, 14 px, large numbers at weight 600; JetBrains Mono in the terminal.
- Shape: 22 px corners, 1 px lines, soft shadows, regular density.
- Bar: the island at the top centre with a pill on each side. Panels grow out of what opened them.
- Motion: 260 ms in, 150 ms out, a small spring, 8 px of travel, from 96% size.
- Windows: gaps of 6 and 12 px, a 1 px frame in the accent, 20 px corners, soft shadow, blur.

Contrast (WCAG 2): body text on surfaces 11:1 or more; secondary text 5.8:1 or more; hint text and the accent,
second accent and status colours 4.5:1 or more on both panel tones, since the shell also sets them as small text
(`tests/themes.py`); text on an accent fill is forced to 4.5:1 or more by `Themes.resolve`. Captions are at least
12 px and labels 13 px, before Appearance > Text size.

## Rules

1. **Layout belongs to the user, look to the theme.** Any set of bar items and any dock place works with any theme.
2. **Colour marks state.** The accent is on the current workspace, selection, toggles that are on, the
   focused window's frame and the one thing to press (the launcher's selection is a neutral plate: app icons carry the colour there). Panels stay in tone steps.
3. **One icon language.** Material Design Icons from the bundled Nerd Font for every shell glyph, except in the menu bar,
   whose icons are drawn (`BarIcon.qml`): the lit part is the reading, a faint track is the rest, colour only marks a state; tray
   icons are drawn in the bar's ink (Settings → Icons can keep app colours); app icons from the icon theme.
4. **Type does the work.** One UI face, at most one display face; tabular figures for numbers.
5. **Motion confirms, never delays.** Panels open out of the trigger's side on the theme's curve, exit
   faster than they enter, animate only transform and opacity, and take input from the first frame; a
   closing panel takes none. Keyboard-opened panels have no travel worth waiting for. Settings → Theme →
   Motion: a look (the theme's own, Smooth, Snappy, Springy or Minimal, `appearance.motionStyle`, Theme.qml
   `looks`) sets the panel tokens and the Hyprland preset together, each with a live preview; Animations:
   Full (the look), Reduced (90 ms fades, nothing moves), Off.
6. **One kind of depth.** Soft shadows; no hard offset blocks, glows or corner brackets.
7. **Any screen.** Sizes are logical px: a 1920×1200 screen at scale 1.2 has 1600×1000;
   panels are capped to the room between bar and dock and kept on their monitor.

## Tokens

Components take every size, time and colour from `Theme.qml`; `tests/no-hardcode.sh` fails on a literal duration,
`Easing.OutCubic` or font size outside it (a line marked `one-off` or `palette` may).

| Kind | Tokens |
|---|---|
| Type | fontCaption, fontLabel, fontSize, fontTitle, fontHeading, fontDisplay, fontHero (from the theme's body size and Settings' text size); fontBadge 9 |
| Glyphs (icon font) | glyphXs 12, glyphS 14, glyph 16, glyphL 20, iconLarge 32; app icons iconSmall 16 to iconApp 48 |
| Space and shape | spaceXs..spaceXl (times the theme's density), rowHeight, controlHeight, radiusSmall, radius, radiusLarge, radiusPanel |
| Colour and state | base, surfaceColor, raised, text, subtext, muted, accent, accent2, success, warning, error; fill, fillHover, fillActive; accentWash; segOn (theme's `popup.segments`) |
| Motion | enter, exit, curve, travel, startScale, pressScale (the look and the animation level); anim, animFast, easing (small changes); pulse, blink (live things); pop, popFade, stagger, popFrom, popOvershoot (a group arriving, full motion only) |

## Light and dark

`theme.json` holds the dark half; its `alt` holds what changes in light (colours, window frame colours, `term`, `wall`).
Settings → Theme → Light or dark switches them, and GTK apps, the terminal, window frames, the lock screen and the wallpaper
follow.

## Your own themes

Copy a theme folder into `~/.config/hyprism/themes/<id>/` and edit its `theme.json`; see [THEMES.md](THEMES.md). A
folder with the id of a shipped theme replaces it. There is no in-app builder.

## Adjusting the look

Settings → Theme writes your changes to `appearance.custom.<theme>`: accent, accent2, radius, gapsIn, gapsOut, border, font, size,
window motion, shadow, blur. `Themes.resolve` lays them over the theme and ignores a bad value; Reset removes them. The bar and dock
are not part of it: they are one layout (`bar.layout`, see [bar.md](bar.md)). The window frame is Settings → Window Look → Border
(the styles are in `WindowFrames.js`, shared by ThemeSync and the previews).

## Where the look reaches

| Target | How |
|---|---|
| Shell (bar, dock, panels, launcher, notifications, OSD, Settings) | Theme tokens, live |
| Hyprland frames, gaps, rounding, shadow, blur, motion | `ThemeSync` → `hyprctl eval` + `hypr/settings/theme.lua` |
| Lock screen | `LockScreen.qml` layout → `hypr/settings/hyprlock-theme.conf`; Settings preview draws the same list |
| Terminal | `ghostty/theme.conf` → `themes/<Theme>` |
| GTK apps | gsettings: light/dark, accent, icons, font, cursor |
| Qt apps | `qt6ct/qt6ct.conf`: icons, fonts |
| Any other app, Flatpak too | `fontconfig/conf.d/50-hyprism.conf`: a font you chose stands for `sans-serif` and `system-ui` |
| Wallpaper | `theme-wallpaper <design>` (ImageMagick, drawn once) → hyprpaper |
