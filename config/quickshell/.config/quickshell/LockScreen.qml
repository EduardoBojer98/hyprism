pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// The lock screen's layout, in one place: three designs (Settings > Lock Screen, or the theme's own, theme.json
// lock.style), each built from the same modules (date, greeting, you, battery, keyboard layout, now playing).
//   horizon  the picture first: a huge clock up top, the sign-in low down
//   tiles    a tile per module around the clock; the grid closes up when one is off
//   column   a panel down the left with the hours over the minutes, the picture free on the right
// `layout` describes a design in hyprlock's terms (position from an edge or the middle, y up, text in points)
// on a 1600x1000 screen; ThemeSync writes it to hyprlock as `conf`, sized to the real screens, and LockPreview
// draws the same list, so the preview and the real lock screen can't disagree.
Singleton {
    id: root

    readonly property var l: Config.lockscreen
    readonly property var styles: ["horizon", "tiles", "column"]
    readonly property string style: styles.includes(l.style) ? l.style : styles.includes(Theme.current.lock?.style) ? Theme.current.lock.style : "horizon"
    readonly property bool h24: Config.bar.clock24
    readonly property string avatarPath: l.avatar === "" ? "" : l.avatar.replace(/^~/, Quickshell.env("HOME"))
    // hyprlock rounds a picture but doesn't crop it (a wide photo became a pill over your name): it gets a square copy
    property string avatarSquare: ""
    onAvatarPathChanged: { avatarSquare = ""; squarer.running = false; if (avatarPath) squarer.exec(["sh", "-c", squarer.script, "sh", avatarPath, Quickshell.env("HOME") + "/.cache/hyprism/lock-avatar-" + Qt.md5(avatarPath) + ".png"]) }
    Process {
        id: squarer
        readonly property string script: 'mkdir -p "${2%/*}" && magick "$1[0]" -auto-orient -resize 512x512^ -gravity center -extent 512x512 "$2" && printf %s "$2"'
        stdout: StdioCollector { onStreamFinished: root.avatarSquare = text }
    }
    readonly property bool battery: l.widgets.includes("battery") && Sys.hasBattery
    readonly property bool media: l.widgets.includes("media")
    readonly property bool kbd: l.widgets.includes("layout")

    // ---- colours -------------------------------------------------------------------------------
    // Settings > Lock Screen "Colours from its picture" (WallpaperColours.qml), else the desktop's
    readonly property color accent: WallpaperColours.lockAccent ? Qt.color(WallpaperColours.lockAccent) : Theme.accent
    readonly property color accent2: WallpaperColours.lockAccent2 ? Qt.color(WallpaperColours.lockAccent2) : Theme.accent2
    // those are picked to sit on a dimmed picture; on a light panel they can be too pale to read
    readonly property color panelAccent: Themes.contrast(accent, Theme.surfaceColor) >= 3 ? accent : Theme.accent
    // text on the picture: light, unless a light theme's dark text sits on a bright picture
    readonly property bool darkInk: Theme.light && l.brightness >= 0.6
    readonly property color ink: darkInk ? Theme.text : Theme.onImage
    function tone(name) {
        return ({ ink: ink, inkMuted: Qt.alpha(ink, 0.88), accent: accent,
                  text: Theme.text, muted: Theme.subtext, panelAccent: panelAccent,
                  onAccent: Qt.color(Themes.textOn(panelAccent, Theme.c)),
                  warn: darkInk || !Theme.light ? Theme.warning : Theme.onImage, panelWarn: Theme.warning,
                  pill: Qt.alpha(Theme.surfaceColor, 0.78), tile: Qt.alpha(Theme.surfaceColor, 0.84), panel: Qt.alpha(Theme.surfaceColor, 0.96),
                  disc: Qt.alpha(Theme.text, 0.13), field: Theme.raised })[name] ?? ink
    }
    // text straight on the picture gets a soft dark shadow, so it reads over bright and busy spots too
    function shadowed(e) { return !darkInk && ["ink", "inkMuted", "warn"].includes(e.colour) }

    // ---- the three designs -----------------------------------------------------------------------
    // your picture, or your initial on a disc; x, y is the disc's place, d its size
    function face(d, disc, at) {
        if (avatarPath) return [Object.assign({ role: "avatar", w: d, hgt: d }, at)]
        const size = Math.round(d * 0.34), lift = Math.round((d - size * 1.61) / 2)   // 1.61: a line of text, in px per point
        const text = Object.assign({}, at, { y: at.v === "bottom" ? at.y + lift : at.y, x: at.h === "left" ? at.x + Math.round(d / 2 - size * 0.45) : at.x })   // shortcut: 0.45 = half a capital's width; exact centring from the left edge needs hyprlock to centre text in a box
        return [Object.assign({ role: "shape", w: d, hgt: d, r: d / 2, colour: disc }, at),
                Object.assign({ role: "initial", size: size, weight: Font.DemiBold, colour: "text" }, text)]
    }
    readonly property string who: l.greeting ? "greeting" : l.user ? "name" : ""   // the line over the field

    function horizon() {
        const out = [], top = { h: "center", v: "top", x: 0 }, low = { h: "center", v: "bottom", x: 0 }
        if (l.date) out.push(Object.assign({ role: "date", size: 20, weight: Font.DemiBold, colour: "inkMuted", y: -84 }, top))
        out.push(Object.assign({ role: "clock", size: 150, weight: Theme.displayWeight, display: true, colour: "ink", y: l.date ? -96 : -60 }, top))
        out.push(Object.assign({ role: "input", w: 300, hgt: 50, r: 25, colour: "pill", y: 104 }, low))
        out.push(Object.assign({ role: "caps", size: 12, weight: Font.DemiBold, colour: "warn", y: 72 }, low))
        if (who) out.push(Object.assign({ role: who, size: 15, weight: Font.DemiBold, colour: "ink", y: 170 }, low))
        if (l.user) out.push(...face(76, "pill", Object.assign({ y: who ? 206 : 172 }, low)))
        if (media) out.push(Object.assign({ role: "media", size: 12, weight: Font.Medium, colour: "inkMuted", max: 48, y: 30 }, low))
        return out.concat(corner())
    }
    // the battery in the top-right corner, where a status bar keeps it
    function corner() {
        return battery ? [{ role: "battery", size: 13, weight: Font.DemiBold, colour: "ink", h: "right", v: "top", x: -36, y: -28 }] : []
    }

    function tiles() {
        const W = 760, G = 14, big = 492, small = W - G - big, H = 232, cy = (H + G) / 2
        const right = W / 2 - small / 2, left = -W / 2 + big / 2, out = []
        const at = (x, y) => ({ h: "center", v: "center", x: x, y: y })
        const tile = (x, y, w, h, colour) => out.push(Object.assign({ role: "shape", w: w, hgt: h, r: Math.min(28, Math.round(h * 0.4)), colour: colour ?? "tile" }, at(x, y)))
        // the clock, with the date as the one solid accent tile
        tile(l.date ? left : 0, cy, l.date ? big : W, H)
        out.push(Object.assign({ role: "clock", size: l.date ? 108 : 128, weight: Theme.displayWeight, display: true, colour: "text" }, at(l.date ? left : 0, cy)))
        if (l.date) {
            tile(right, cy, small, H, "panelAccent")
            out.push(Object.assign({ role: "weekday", size: 15, weight: Font.DemiBold, colour: "onAccent" }, at(right, cy + 72)),
                     Object.assign({ role: "day", size: 72, weight: Theme.displayWeight, display: true, colour: "onAccent" }, at(right, cy)),
                     Object.assign({ role: "month", size: 15, weight: Font.DemiBold, colour: "onAccent" }, at(right, cy - 72)))
        }
        // you and the password, beside the small modules
        const extras = [battery && "battery", kbd && "kbd", media && "media"].filter(Boolean), sx = extras.length ? left : 0
        tile(sx, -cy, extras.length ? big : W, H)
        const rows = [l.user && ["face", 64, 8], who && [who, 24, 14], ["input", 48, 0]].filter(Boolean)
        let y = -cy + rows.reduce((a, r) => a + r[1] + r[2], 0) / 2
        for (const [role, h, gap] of rows) {
            const p = at(sx, y - h / 2)
            if (role === "face") out.push(...face(64, "disc", p))
            else if (role === "input") out.push(Object.assign({ role: "input", w: 340, hgt: h, r: h / 2, colour: "field" }, p))
            else out.push(Object.assign({ role: role, size: 15, weight: Font.DemiBold, colour: "text" }, p))
            y -= h + gap
        }
        const each = (H - G * (extras.length - 1)) / extras.length
        extras.forEach((role, i) => {
            const p = [right, -cy + H / 2 - each / 2 - i * (each + G)]
            tile(p[0], p[1], small, each)
            out.push(Object.assign({ role: role, size: role === "battery" ? 15 : 12, weight: Font.DemiBold, colour: "text", max: 20 }, at(p[0], p[1])))
        })
        out.push(Object.assign({ role: "caps", size: 12, weight: Font.DemiBold, colour: "warn" }, at(0, -H - G / 2 - 30)))
        return out
    }

    function column() {
        const pad = 64, top = { h: "left", v: "top", x: pad }, low = { h: "left", v: "bottom", x: pad }
        const out = [{ role: "shape", w: 520, full: true, r: 0, colour: "panel", h: "left", v: "bottom", x: 0, y: 0 }]
        if (l.date) out.push(Object.assign({ role: "date", size: 17, weight: Font.DemiBold, colour: "muted", y: -60 }, top))
        // the numerals' own side bearing would set them in from the text above and below: 14 px back
        const y = l.date ? -28 : 12, big = { size: 260, weight: Math.max(Theme.displayWeight, Font.DemiBold), display: true, h: "left", v: "top", x: pad - 14 }
        out.push(Object.assign({ role: "hours", colour: "text", y: y }, big), Object.assign({ role: "minutes", colour: "panelAccent", y: y - 287 }, big))
        out.push(Object.assign({ role: "input", w: 392, hgt: 52, r: 18, colour: "field", y: 100 }, low))
        out.push(Object.assign({ role: "caps", size: 12, weight: Font.DemiBold, colour: "panelWarn", y: 66 }, low))
        if (l.user) out.push(...face(56, "disc", Object.assign({ y: 172 }, low)))
        if (who) out.push(Object.assign({ role: who, size: 15, weight: Font.DemiBold, colour: "text" }, low, { x: l.user ? pad + 72 : pad, y: 188 }))
        if (media) out.push({ role: "media", size: 12, weight: Font.Medium, colour: "inkMuted", max: 48, h: "right", v: "bottom", x: -36, y: 30 })
        return out.concat(corner())
    }
    function layout(style) { return style === "tiles" ? tiles() : style === "column" ? column() : horizon() }

    // ---- what each role says, on the real lock screen (hyprlock) and in the preview ----------------
    property string niceName: Quickshell.env("USER") ?? ""   // for the preview; the lock screen asks for itself (`account`)
    Process { running: true; command: ["sh", "-c", root.account + "printf '%s' \"$n\""]; stdout: StdioCollector { onStreamFinished: if (text) root.niceName = text } }
    readonly property string kbdName: Keyboard.layouts[Keyboard.active]?.name ?? Keyboard.short
    readonly property string capsText: "Caps Lock is on"
    // the layout is written in the password field, except where it has a tile of its own
    function placeholder(style, name) { return "Enter password" + (kbd && style !== "tiles" ? "  ·  " + name : "") }
    function cut(text, max) { return text.length > max ? text.slice(0, max - 1).trim() + "…" : text }   // as awk cuts it in hyprText
    function previewText(e, now) {
        const t = f => Qt.formatTime(now, f), d = f => Qt.formatDate(now, f), h = now.getHours()
        switch (e.role) {
        case "clock": return h24 ? t("HH:mm") : t("h:mm AP").split(" ")[0]
        case "hours": return h24 ? t("HH") : t("hh AP").split(" ")[0]
        case "minutes": return t("mm")
        case "date": return d("dddd, d MMMM")
        case "weekday": return d("dddd")
        case "day": return d("d")
        case "month": return d("MMMM")
        case "greeting": return "Good " + (h < 5 || h >= 18 ? "evening" : h < 12 ? "morning" : "afternoon") + (l.user ? ", " + niceName : "")
        case "kbd": return "\u{F030C}  " + kbdName
        case "media": return "\u{F075A}  " + cut(Sys.track || "Nothing playing", e.max)
        case "battery": return Sys.batteryGlyph + "  " + Sys.batteryPct + "%"
        case "name": return niceName
        case "initial": return niceName.charAt(0).toUpperCase()
        case "caps": return capsText
        }
        return ""
    }
    // your full name from the account (GECOS), else the login name, into $n
    readonly property string account: "n=$(getent passwd \"$(id -un)\" | cut -d: -f5 | cut -d, -f1); n=${n:-$(id -un)}; "
    function hyprText(e) {
        const date = f => "cmd[update:1000] date +\"" + f + "\""
        switch (e.role) {
        case "clock": return date(h24 ? "%H:%M" : "%-I:%M")
        case "hours": return date(h24 ? "%H" : "%I")
        case "minutes": return date("%M")
        case "date": return date("%A, %-d %B")
        case "weekday": return date("%A")
        case "day": return date("%-d")
        case "month": return date("%B")
        case "greeting": return "cmd[update:60000] h=$(date +%-H); if [ \"$h\" -lt 5 ] || [ \"$h\" -ge 18 ]; then g=evening; elif [ \"$h\" -lt 12 ]; then g=morning; else g=afternoon; fi; "
            + (l.user ? account + "printf 'Good %s, %s' \"$g\" \"$n\"" : "printf 'Good %s' \"$g\"")
        // hyprlock fills $LAYOUT in before running it; a plain label can keep "error" from before the keymap came
        case "kbd": return "cmd[update:1000] printf '%s' '\u{F030C}  $LAYOUT'"
        // title · artist. Not playerctl --format: its {{ }} is hyprlang's expression syntax, and the label would
        // show hyprlock's "Sample Text"
        case "media": return "cmd[update:2000] m=$(playerctl metadata title 2>/dev/null); a=$(playerctl metadata artist 2>/dev/null); [ -n \"$a\" ] && m=\"$m · $a\"; "
            + "printf '\u{F075A}  %s' \"$(printf %s \"${m:-Nothing playing}\" | awk '{ if (length($0) > " + e.max + ") { $0 = substr($0, 1, " + (e.max - 1) + "); sub(/ +$/, \"\"); $0 = $0 \"…\" } print }')\""
        case "battery": return "cmd[update:5000] d=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); [ -n \"$d\" ] && { b=$(cat \"$d/capacity\"); s=$(cat \"$d/status\"); "
            + "if [ \"$s\" = Charging ]; then g='\u{F0084}'; elif [ \"$b\" -gt 90 ]; then g='\u{F0079}'; elif [ \"$b\" -gt 60 ]; then g='\u{F0080}'; "
            + "elif [ \"$b\" -gt 35 ]; then g='\u{F007E}'; elif [ \"$b\" -gt 15 ]; then g='\u{F007B}'; else g='\u{F008E}'; fi; printf '%s  %s%%' \"$g\" \"$b\"; }"
        case "name": return "cmd[update:0] " + account + "printf '%s' \"$n\""
        case "initial": return "cmd[update:0] " + account + "printf '%s' \"$n\" | awk '{ print toupper(substr($0, 1, 1)) }'"
        // the keyboard's Caps Lock light, read twice a second (hyprlock has no caps lock variable for labels)
        case "caps": return "cmd[update:500] grep -qs 1 /sys/class/leds/*capslock/brightness && printf '%s' '" + capsText + "'"
        }
        return ""
    }

    // ---- hyprlock --------------------------------------------------------------------------------------
    // hyprlock counts in a screen's own pixels and has one layout for every screen (an empty monitor also covers one
    // plugged in while locked), so the design is sized to the smallest screen there is now
    readonly property real k: {
        const all = Quickshell.screens.map(s => { const z = Hyprland.monitorFor(s)?.scale ?? 1; return Math.min(s.width * z / 1600, s.height * z / 1000) }).filter(v => v > 0)
        return all.length ? Number(Math.min(...all).toFixed(3)) : 1
    }
    function px(v) { return Math.round(v * k) }
    function hex(c) { return c.toString().slice(1, 7) }
    function rgba(c) { return "rgba(" + [c.r, c.g, c.b].map(v => Math.round(v * 255)).join(", ") + ", " + Number(c.a.toFixed(2)) + ")" }
    // hyprlock picks the face by its full name: "Outfit Light". A family whose own name ends in the weight
    // ("Archivo Black") gets a trailing comma, or Pango reads it as Archivo at weight Black and draws it regular.
    function family(e) {
        const f = e.display ? Theme.displayFont : Theme.font
        const w = ({ 300: " Light", 500: " Medium", 600: " SemiBold", 700: " Bold", 800: " ExtraBold", 900: " Black" })[e.weight ?? 400] ?? ""
        return w && f.endsWith(w) ? f + "," : f + w
    }
    function block(kind, lines) { return kind + " {\n    monitor =\n" + lines.map(l => "    " + l + "\n").join("") + "}\n" }
    readonly property string conf: {
        let s = "# The layout: LockScreen.qml (" + Theme.current.name + ", " + style + ", sized x" + k + ")\n"
        // motion: a soft fade in and out, and the field's colour change eased; none in reduced motion
        s += Theme.moves ? "animations {\n    enabled = true\n    bezier = soft, 0.25, 0.1, 0.25, 1\n    animation = fadeIn, 1, 4, soft\n"
                         + "    animation = fadeOut, 1, 3, soft\n    animation = inputFieldColors, 1, 3, soft\n    animation = inputFieldDots, 1, 2, soft\n}\n"
                         : "animations {\n    enabled = false\n}\n"
        // the picture's brightness: hyprlock's own setting does nothing without blur
        s += block("shape", ["size = 100%, 100%", "color = rgba(0, 0, 0, " + Number((1 - l.brightness).toFixed(2)) + ")", "rounding = 0", "position = 0, 0", "halign = center", "valign = center"])
        // drawn in the list's order: with this many elements of one zindex, hyprlock's sort shuffles them
        layout(style).forEach((e, i) => {
            const place = ["zindex = " + (i + 1), "position = " + px(e.x) + ", " + px(e.y), "halign = " + e.h, "valign = " + e.v]
            if (e.role === "shape")
                s += block("shape", ["size = " + px(e.w) + ", " + (e.full ? "100%" : px(e.hgt)), "color = " + rgba(tone(e.colour)), "rounding = " + px(e.r), ...place])
            else if (e.role === "avatar")
                s += block("image", ["path = " + (avatarSquare || avatarPath), "size = " + px(e.w), "rounding = -1", "border_size = 2", "border_color = rgb(" + hex(accent) + ")", ...place])
            else if (e.role === "input")
                // the outline carries the state (checking, wrong, Caps Lock); at rest it is a hairline
                s += block("input-field", ["size = " + px(e.w) + ", " + px(e.hgt), "outline_thickness = 2", "rounding = " + px(e.r),
                    "outer_color = " + rgba(Theme.strokeStrong), "inner_color = " + rgba(tone(e.colour)), "font_color = rgb(" + hex(Theme.text) + ")", "font_family = " + Theme.font,
                    "check_color = rgb(" + hex(accent2) + ")", "fail_color = rgb(" + hex(Theme.error) + ")", "capslock_color = rgb(" + hex(Theme.warning) + ")",
                    "placeholder_text = <span foreground=\"##" + hex(Theme.subtext) + "\">" + placeholder(style, "$LAYOUT") + "</span>",
                    "fail_text = $FAIL", "fail_timeout = 2500", "fade_on_empty = false", "dots_center = true", "dots_size = 0.24", "dots_spacing = 0.4", "dots_rounding = -1", ...place])
            else
                s += block("label", ["text = " + hyprText(e), "font_size = " + px(e.size), "font_family = " + family(e), "color = " + rgba(tone(e.colour)),
                    ...(shadowed(e) ? ["shadow_passes = 3", "shadow_size = 4", "shadow_color = rgba(0, 0, 0, 0.8)", "shadow_boost = 1.2"] : []), ...place])
        })
        return s
    }
}
