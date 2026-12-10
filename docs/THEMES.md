# Themes

A theme is a whole desktop design: colours, fonts, corners, spacing, the bar and dock look, how panels open, the lock
screen, the terminal colours and the wallpaper. Every theme has a dark and a light half.

One ships: **Lumen**, black and charcoal with one emerald accent, the Dynamic Island's look (2026-12-10). Atlas,
Console, Glass, Reactor, Pebble, Poster and Monolith were removed; if you used one, you are moved to Lumen with your
adjustments kept (Config.qml `renamedThemes`, migrations 0006 and 0008).

There is one look and no theme switching. Settings → **Appearance** changes it for the whole desktop: light or
dark, the accent and second colour (or colours from your wallpaper), corners, gaps, window frame, font, text size and
window motion. Your changes are kept in `settings.json` (`appearance.custom.lumen`); each control's first choice is
the default. A custom accent is nudged lighter or darker until it reads on the panels of the half you're on, and
without a second colour of your own the second one follows your accent.

`themes/lumen/` holds the design itself:

```
themes/lumen/
  theme.json      every value of the design
  wallpaper.sh    how its two wallpapers are drawn
```

## What is in theme.json

| Part | What it sets |
|---|---|
| `name`, `about`, `order` | Its name, one line about it, and its place in the list |
| `dark` | `true` if this half is the dark one |
| `colour` | 13 colours: `ground` (desktop, bar), `surface` (panels), `raised` (controls), `line`, `text`, `muted`, `faint`, `accent`, `onAccent` (text on the accent), `accent2`, `ok`, `warn`, `err` |
| `alt` | The other half: its `dark`, `colour`, `term`, `wall`, and window border colours (`hypr.active`, `hypr.inactive`) |
| `font` | `ui`, `display` (clocks, big numbers), `mono`, `size` in px, `displayWeight` |
| `shape` | `radius`, `radiusSmall`, `line` (panel border px), `material`: `solid` or `glass`, `density`: `compact`, `regular` or `roomy` (spacing everywhere; default `regular`) |
| `bar` | Edge, size, floating or attached, fill, how items speak (`voice`: `icons`, `mixed`, `words`, `caps`), workspace style, `sep` (rules between items), `sepStyle` (`line`; `slash`: the rule leans like a HUD segment cut; `pip`: a small square), `dimLabels` (a readout's word or glyph dimmed, its value in ink), and the items in `start`, `center`, `end` |
| `dock` | Edge, shape, hover effect, running mark, fill |
| `osd` | `style`: `bar`, `numeral` (a big number over ten blocks) or `ascii` (a mono meter) |
| `notify` | `corner` and `kind`, the banners' and the notification centre's structure: `card` (soft cards, the icon in a soft circle, a folded group peeks out as two card edges, slide and fade in), `block` (a thick accent bar, the title in the display font, a hard shadow in `accent2`, slides in from the left with a small overshoot, red when urgent), `line` (log lines in mono, newest on top: `23:19 [app] title — body`, actions as `[open] [dismiss]`, a new line types in), or `bubble`, `tag`, `compact`. Settings > Notifications can pick another |
| `popup` | Panel depth (`soft`, `hard`, `glow`, `none`), decoration, `decorColour` (`accent` or `accent2`: the colour of that decoration), tile style, `segments` (`text` or `accent`: the chosen part of a segmented control), `layout`: the Control Center's structure (`cards`: soft cards, pill sliders with the icon inside, two wide toggles with their state to a row, a media card tinted by the album art; `bento`: tiles of different sizes, Wi-Fi and Bluetooth wide, the first toggle a 2×2 block, hard shadows they press into, section names in capitals in the display font; `hud`: `// sound` headers, `vol [████████░░] 80` meters, `[x] wifi` lines, `mode: <balanced>`, corner brackets around each section that draw in on open) |
| `motion` | How panels open: `enter` and `exit` in ms, `curve`, `travel`, `scale`, `press` |
| `feel` | Each theme's signature in full motion: `press` (`scale`; `sink`, a 1 px drop that springs back; `shadow`, the button pushes into a hard block in `accent2`) and `focus` (`ring`, or `reticle`: corner marks that close in) |
| `launcher`, `notify` | Launcher placement and look; where notifications appear and their shape |
| `launcher.style` | A launcher style (Launcher.qml `styles`, e.g. `spotlight`) as the theme's own: it replaces `layout` while Settings > Search & Launcher is on the theme's own. Lumen: `spotlight` |
| `launcher.layout` | The launcher's structure: `grid` (one glass sheet with the search field in it, a Recent row and bare app icons, a soft selection wash), `sheet` (the query as a display-font header, big rows with a first-letter index and a category tag, the selection an inverse block on a hard shadow) or `prompt` (a `❯ query` line with a block caret, numbered text rows with a `>` on the selection, matches in accent, `[enter] open` hints). Empty: the plain list. A style picked in Settings > Search & Launcher brings its own structure instead |
| `hypr` | Window gaps, border, rounding, border colours, shadow, blur, animation preset, `frame`: `accent`, `gradient` or `rainbow` (the focused window's frame) |
| `lock` | Lock screen `clock` style, `align` (`split`: the clock up top, your name and the password field low down; `center`, `top`, `bottom`, `left`: one column), and `scene`, the composition around it: `soft` (a time-of-day greeting, a shadowed password pill, a now-playing pill), `blocks` (a paper panel with accent and `accent2` blocks, a square field with a hard shadow) or `boot` (a boot log that types in, then `login:`, a `password: ****` line and the keyboard `layout:`; all at once in reduced motion). Settings > Lock Screen's preview draws the same layout |
| `power` | `style` of the power menu: `tiles` (icon tiles), `row` (one line of round buttons), `blocks` (giant display-type blocks with their key, hard shadows) or `list` (numbered mono lines, `1) lock`). Every style takes the keys L S H O R P and 1–6 |
| `term` | The terminal's colours: `background`, `foreground`, `cursor`, `cursorText`, `selection`, `selectionText`, `palette` (16 colours), and its look: `cursorStyle` (`block`, `bar`, `underline`, `block_hollow`), `blink`, `padding` `[x, y]`, `prompt`: the starship prompt and fastfetch card preset (`rounded` pills, `blocks` on a heavy rail, `brackets` as an ascii HUD) |
| `wall` | The wallpaper's name: a picture `<wall>.png` in the folder, or a recipe with that name in `wallpaper.sh` |
| `icons` | The icon theme it starts with (a folder name; `Papirus` and `breeze` follow light and dark). Settings > Icons can pick another |
| `cursor` | The cursor theme it starts with (a folder name; empty = the system's). A missing one falls back to the system cursor. Settings > Cursor can pick another |

The design rules behind the shipped themes are in [DESIGN.md](DESIGN.md).

## Wallpaper

Put a picture in the theme folder named after `wall` (and after `alt.wall` for the other half): `mine.png`,
`mine-light.jpg`. Or write `wallpaper.sh`, a small ImageMagick recipe; the shipped themes do this so the
wallpaper always matches the palette and no pictures are stored in the repo. Settings → Wallpaper is for using
your own pictures regardless of the theme.

## Colours from your wallpaper

Settings → Wallpaper → "Colours from the wallpaper" lets the accent and second accent follow a picture you chose
yourself (`appearance.wallpaperColours`). It is off by default and does nothing while the wallpaper is one a theme
draws or ships. `wallpaper-colours IMAGE [dark|light] [SURFACE]` picks the colours; their lightness is adjusted
(hue stays) so each keeps at least 6:1 contrast on the theme's panels, and the text on an accent is still checked.
They are saved like your own adjustments for the active theme (`appearance.custom`), after remembering the accents
they replace. Switch the toggle off, go back to the theme's wallpaper or change theme, and the earlier accents
return. A picture with no colour in it (grey) changes nothing.

## Contrast is checked

```bash
python3 tests/themes.py
```

checks every shipped theme, both halves: body text 7:1, secondary text 4.5:1 and captions 3:1 against the panel
and the desktop; text on the accent 4.5:1; the accent, second accent and the ok / warn / error colours 3:1
against the panel; the bar's text on the bar; the terminal's text 7:1 and its six colours 3:1; and that the
wallpaper exists. CI runs it on every push. A theme added to `themes/` must pass.

## What follows the theme today

Hyprland (borders, gaps, rounding, shadow, blur, animation), the whole shell (bar, dock, launcher, menus,
notifications, on-screen display, Settings), the lock screen, GTK 3 and 4 apps, Qt apps (through `qt6ct`;
a Qt app that is already running takes the colours when you restart it), the Ghostty terminal, btop, the shell
prompt (starship), the app picker (fuzzel), the cursor and icon theme, and the wallpaper.

- btop: pick the theme once in btop's Options: `color_theme = "hyprism"`. If you have no `btop.conf`, one is
  written for you; yours is never edited.
- Prompt: the fish config points starship at `~/.config/hyprism/starship.toml`, a copy of `starship.toml` with
  the theme's colours in its `[palettes.hyprism]` block. New prompts pick it up at once.
- Qt: `~/.config/qt6ct/qt6ct.conf` is written only if you have none; your own is never overwritten.

Still to do: the login screen. It runs as another user before you log in and differs per distro's display
manager, so there is no one place for the theme to write to.
