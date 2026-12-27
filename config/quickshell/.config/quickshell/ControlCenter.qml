pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "WidgetGrid.js" as Grid

// Control Center, opened beside its bar item (the quick-settings item, Super+C, `qs ipc call controlcenter toggle`):
// a head (battery, Edit, Settings, Lock, Power) over one grid of blocks. This is what the blocks are, what is on the panel
// and how it changes; ControlCenterView.qml draws it, for the panel and for its editor in Settings alike.
//   a block    "wifi:2x1": an id and its size in cells. `items` lists the built-in ones; "action:<id>", "app:<id>" and
//              "settings:<page>" are blocks too. Each layout keeps its own list (Config.controlCenter.blocks)
//   a layout   `layouts`: columns, row height, corners, and how a block's list (Wi-Fi networks, devices) opens
// Lists are ControlCenterList.qml; the same ones open in the bar items' flyouts (Flyouts.qml).
Singleton {
    id: cc

    readonly property bool open: IslandState.view === "controlcenter"

    // ---- layouts ----
    // opens: "grow" (out of its block, over the panel), "page" (slides in over it), "inline" (under its row), "side" (beside)
    readonly property var layouts: ({
        orbs: { name: "Orbs", about: "Circles, pills and upright sliders. A list grows out of its block.", opens: "grow",
                blocks: ["wifi:2x1", "sound:1x2", "screen:1x2", "bt:2x1", "media:2x2", "focus:2x1", "nightlight:1x1", "darkmode:1x1", "power:2x1", "caffeine:1x1", "screenshot:1x1"] },
        tiles: { name: "Tiles", about: "The whole tile lights up when it is on. A list opens as its own page.", opens: "page",
                 blocks: ["screen:4x1", "sound:4x1", "wifi:2x1", "bt:2x1", "focus:2x1", "caffeine:2x1", "nightlight:1x1", "darkmode:1x1", "record:1x1", "screenshot:1x1", "media:4x1", "power:4x1"] },
        rows: { name: "Rows", about: "A plain list with names and states. A row unfolds in place.", opens: "inline",
                blocks: ["wifi:4x1", "bt:4x1", "focus:4x1", "sound:4x1", "screen:4x1", "nightlight:2x1", "darkmode:2x1", "caffeine:2x1", "phone:2x1", "record:2x1", "screenshot:2x1", "media:4x1", "power:4x1"] },
        shelf: { name: "Shelf", about: "Wide and low. A list opens beside the blocks, so nothing moves.", opens: "side",
                 blocks: ["wifi:2x1", "focus:2x1", "media:2x2", "sound:1x2", "screen:1x2", "bt:2x1", "caffeine:2x1", "nightlight:1x1", "darkmode:1x1", "record:1x1", "screenshot:1x1", "power:4x1", "colorpicker:1x1", "ocr:1x1", "clipboard:1x1", "emoji:1x1"] }
    })
    readonly property string layout: layouts[Config.controlCenter.layout] ? Config.controlCenter.layout : "orbs"
    readonly property string opens: layouts[layout].opens
    readonly property int innerWidth: customWidth - pad * 2                          // four cells and their gaps
    readonly property real cell: (innerWidth - gap * 3) / 4
    // Orbs: as tall as a cell is wide, so one cell is a circle, but no taller than 68: a wide panel gets pills, not huge circles
    readonly property int rowHeight: Math.round(Math.max(Theme.hit, layout === "orbs" ? Math.min(cell, 68 * Theme.fontScale) : layout === "rows" ? Theme.fontSize * 2 + 12 : 52 * Math.max(1, Theme.fontScale)))
    // Shelf: eight cells wide where they fit beside the island, else four; the list has a column of its own where that fits
    // too, else it lies over the half its block isn't in
    readonly property var screen: Quickshell.screens.find(x => x.name === IslandState.screen) ?? Quickshell.screens[0] ?? null
    readonly property int room: (screen?.width ?? 0) * (IslandState.side === "center" ? 1 : 0.5) - 100 - pad * 2 - Theme.barMargin
    readonly property int columns: layout === "shelf" && room >= innerWidth * 2 + gap ? 8 : 4
    readonly property bool listBeside: columns === 4 || room >= innerWidth * 3 + gap * 2

    // ---- what is on the panel ----
    function sizeName(size) { return size.replace("x", " \u00D7 ") }   // "2 × 1": cells wide by cells high
    // the sizes a block comes in, smallest first (the brightness keeps its own while the backlight isn't read yet)
    readonly property var sizes: ({ tile: ["1x1", "1x2", "2x1", "3x1", "4x1", "2x2"], slider: ["1x2", "2x1", "1x3", "3x1", "1x4", "4x1", "2x2", "4x2"],
                                    media: ["2x2", "4x1", "3x2", "4x2"], power: ["2x1", "3x1", "4x1"] })
    function sizesOf(id) {   // Rows has one-row blocks wide enough for a name
        const s = sizes[id === "screen" ? "slider" : info(id).kind] ?? sizes.tile
        return layout === "rows" ? s.filter(x => x.endsWith("x1") && x !== "1x1") : s
    }
    // the size it is added in: a slider, the media and the power mode take a whole row where there are no tall blocks
    function firstSize(id) { const k = info(id).kind; return k === "power" || ["tiles", "rows"].includes(layout) && k !== "tile" ? "4x1" : sizesOf(id)[0] }
    // the list of this layout: yours or the standard one, then your actions that ask to be shown here (Settings > Actions)
    readonly property var saved: {
        const list = Array.from(Config.controlCenter.blocks?.[layout] ?? layouts[layout].blocks), sizes = {}
        for (const k of list) if (known(Grid.idOf(k))) sizes[Grid.idOf(k)] = sizesOf(Grid.idOf(k))
        const out = Grid.clean(list, sizes)
        return out.concat(userTiles.map(a => "action:" + a.id).filter(id => !sizes[id]).map(id => id + ":" + firstSize(id)))
    }
    // the ones drawn: what this computer lacks is left out, and media while nothing plays; the editor shows media always,
    // and an app or action that is gone, so it can be taken off
    function shown(editing, list) { return (list ?? saved).filter(k => { const id = Grid.idOf(k); return available(id) || editing && (id === "media" || info(id).gone === true) }) }
    // built-in blocks that could be added
    readonly property var unused: Object.keys(items).filter(id => !id.startsWith("action:") && available(id, true) && !saved.some(k => Grid.idOf(k) === id))

    // ---- changing it (the panel's own editing and Settings > Control Center) ----
    property var undos: []   // earlier lists of this layout, while the panel is being edited
    onLayoutChanged: undos = []
    function write(list) {
        const all = Config.plain(Config.controlCenter.blocks) ?? {}
        all[layout] = list
        return Config.set("controlCenter", "blocks", all)
    }
    function save(list) {
        if (JSON.stringify(list) === JSON.stringify(saved)) return
        const old = saved.slice()
        if (write(list) === "") undos = undos.concat([old]).slice(-40)
    }
    function undo() { if (undos.length) { write(undos[undos.length - 1]); undos = undos.slice(0, -1) } }
    function has(id) { return saved.some(k => Grid.idOf(k) === id) }
    function sizeOf(id) { return Grid.sizeOf(saved.find(k => Grid.idOf(k) === id) ?? ":" + firstSize(id)) }
    function add(id) { if (!has(id)) save(saved.concat([id + ":" + firstSize(id)])) }
    function remove(id) {
        const own = userTiles.find(a => "action:" + a.id === id)   // it would come back by itself: it stops asking for a place here
        if (own) Config.set("actions", "list", Config.plain(Config.actions.list).map(a => a.id === own.id ? Object.assign(a, { showIn: (a.showIn ?? []).filter(x => x !== "controlcenter") }) : a))
        save(saved.filter(k => Grid.idOf(k) !== id))
    }
    function resize(id, size) { if (sizesOf(id).includes(size)) save(saved.map(k => Grid.idOf(k) === id ? id + ":" + size : k)) }
    function stepSize(id, by) { const s = sizesOf(id), to = s[s.indexOf(sizeOf(id)) + by]; if (to) resize(id, to) }
    function nextSize(id) { const s = sizesOf(id); resize(id, s[(s.indexOf(sizeOf(id)) + 1) % s.length]) }
    // `list` with block `id` in size `size`, where it lands nearest to cell `x`, `y`; the ones that don't show keep their turn
    function placed(list, id, size, x, y) {
        const to = list.map(k => Grid.idOf(k) === id ? id + ":" + size : k), seen = shown(true, to)
        const moved = Grid.place(seen, id, x, y, columns)
        let i = 0
        return to.map(k => seen.includes(k) ? moved[i++] : k)
    }
    // past the ones that don't show, so every press moves it
    function nudge(id, by) {
        const l = shown(true).map(k => Grid.idOf(k)), other = l[l.indexOf(id) + by]
        if (other) save(Grid.move(saved, id, other))
    }
    function edit() { view.expanded = ""; view.picked = ""; undos = []; view.editing = true }   // on the panel itself

    // your actions shown here (Settings > Actions, "Control Center"): small tiles after the built-in ones, "action:<id>"
    readonly property var userTiles: Actions.user.filter(a => (a.showIn ?? []).includes("controlcenter") && !Actions.builtinIds.includes(a.id))
    // A tile runs a registry action (Actions.qml): its id, or the one named here where they differ
    readonly property var actionIds: ({ wifi: "wifi-toggle", record: "record-toggle", monitor: "monswitch", mission: "overview",
                                        screenshot: "shot", colorpicker: "picker" })
    function actionOf(id) { return Actions.get(id.startsWith("action:") ? id.slice(7) : (actionIds[id] ?? id)) }
    function known(id) { return items[id] !== undefined || /^(action|app|settings):/.test(id) }
    // a block shows when it has something to show; a tile when its action is offered here (its `when`)
    function available(id, ever) {
        if (id === "media") return ever === true || Sys.player !== null
        if (["sound", "mic", "screen", "power"].includes(id)) return true
        if (/^(app|settings):/.test(id)) return info(id).gone !== true
        return Actions.available(actionOf(id))
    }
    function isOn(id) { return /^(app|settings):/.test(id) ? false : Actions.isOn(actionOf(id)) }
    // a button closes the panel first (it opens a picker or another panel); a toggle leaves it open
    function activate(id) {
        if (id.startsWith("app:")) { hide(); DesktopEntries.byId(id.slice(4))?.execute(); return }
        if (id.startsWith("settings:")) { hide(); SettingsApp.show(id.slice(9)); return }
        const a = actionOf(id)
        if (a?.kind !== "toggle") hide()
        if (a) Actions.run(a.id)
    }
    // what a block is: { label, glyph, icon (an app's), status, hint, list, kind: tile | slider | media | power, group, gone }
    function info(id) {
        if (items[id]) return Object.assign({ kind: "tile" }, items[id])
        const what = id.slice(id.indexOf(":") + 1), base = { kind: "tile", action: true, status: "" }
        if (id.startsWith("app:")) {
            const e = DesktopEntries.byId(what)
            return Object.assign(base, { label: e?.name ?? what, glyph: "\u{F003B}", icon: e?.icon ?? "", hint: "Opens the app", gone: !e })
        }
        if (id.startsWith("settings:")) {
            const p = SettingsApp.pageOf(what)
            return Object.assign(base, { label: p?.name ?? "Settings", glyph: p?.glyph ?? "\u{F0493}", hint: "Opens its Settings page", gone: false })
        }
        const a = id.startsWith("action:") ? Actions.get(what) : null
        return Object.assign(base, { label: a?.name ?? what, glyph: a?.icon || "\u{F140B}", action: a?.kind !== "toggle", hint: a?.description || (a ? Actions.summary(a) : ""),
                                     status: a?.kind === "toggle" ? (Actions.isOn(a) ? "On" : "Off") : "", gone: !a })
    }

    // ---- the sliders: "sound", "mic" and "screen", 0 to 1 (muted reads as nothing) ----
    function nodeOf(id) { return id === "mic" ? Sys.source : Sys.sink }
    function levelOf(id) { return id === "screen" ? Math.max(0, Sys.brightness) / 100 : nodeOf(id)?.audio?.muted ? 0 : (nodeOf(id)?.audio?.volume ?? 0) }
    function setLevel(id, v) {
        if (id === "screen") return Sys.setBrightness(v * 100)
        const a = nodeOf(id)?.audio
        if (a) { a.muted = false; a.volume = v }
    }
    function mute(id) { const a = id === "screen" ? null : nodeOf(id)?.audio; if (a) a.muted = !a.muted }

    // Every built-in block, once: what it shows (glyph, label, status) and which list it opens (`list`: a ControlCenterList
    // name). Whether it's on and what a click does come from its action (actionOf); `action` tiles are never "on".
    readonly property var items: ({
        sound: { label: "Volume", glyph: Sys.sink?.audio?.muted ? "\u{F075F}" : "\u{F057E}", kind: "slider", list: "out", group: "Sound", hint: "The volume, its devices and each app's own" },
        mic: { label: "Microphone level", glyph: Sys.source?.audio?.muted ? "\u{F036D}" : "\u{F036C}", kind: "slider", list: "in", group: "Sound", hint: "How loud the microphone records, and its devices" },
        // without a backlight there is no level to set here: a tile that opens the other screens
        screen: { label: Sys.brightness >= 0 ? "Brightness" : "Screens", glyph: "\u{F00DF}", kind: Sys.brightness >= 0 ? "slider" : "tile", list: "screen", group: "Screen", action: true, status: "", hint: "Brightness, and other screens when there are any" },
        media: { label: "Media", glyph: "\u{F075A}", kind: "media", group: "Sound", hint: "Only while something plays" },
        power: { label: "Power mode", glyph: "\u{F0079}", kind: "power", group: "System", hint: "Silent, Balanced or Performance" },
        wifi: { group: "Connections", label: "Wi-Fi", glyph: Networking.wifiEnabled ? "\u{F05A9}" : "\u{F05AA}", list: "wifi",
                status: !Networking.wifiEnabled ? "Off" : (Sys.wifi?.networks.values.find(n => n.connected)?.name ?? "Not connected") },
        bt: { group: "Connections", label: "Bluetooth", glyph: Sys.adapter?.enabled ? "\u{F00AF}" : "\u{F00B2}", list: "bt",
              status: !Sys.adapter ? "Unavailable" : !Sys.adapter.enabled ? "Off"
                    : (Sys.adapter.devices.values.filter(d => d.connected).map(d => d.name).join(", ") || "On") },
        focus: { group: "System", label: Focus.mode?.name ?? "Focus", glyph: Focus.mode?.icon || "\u{F0594}", status: Focus.status, list: "focus",
                 hint: "Focus modes and Do Not Disturb: click to switch, the arrow for the modes" },
        nightlight: { group: "Screen", label: "Night Light", glyph: "\u{F0599}",
                      status: ({ off: "Off", on: "On", sun: "Sunset to sunrise", schedule: `${Config.nightLight.from}–${Config.nightLight.to}` })[Config.nightLight.mode] },
        phone: { group: "Connections", label: "Phone", glyph: Phone.glyph, list: "phone", status: Phone.status, hint: "Your phone through KDE Connect: battery, ring, send files" },
        caffeine: { group: "Screen", label: "Caffeine", glyph: "\u{F0176}", list: "caffeine", status: Caffeine.remaining(cc.now.getTime()), hint: "Keeps the screen awake" },
        monitor: { group: "Screen", label: "Monitor", glyph: "\u{F0379}", status: cc.monitorHere ? "Here" : "Other PC",
                   hint: cc.monitorHere ? "Shared monitor shows this computer: click to hand it over" : "Shared monitor shows the other computer: click to take it back" },
        keylight: { group: "System", label: "Key light", glyph: cc.kbdLight > 0 ? "\u{F0E5B}" : "\u{F0E5A}",
                    status: ["Off", "Low", "Medium", "High"][cc.kbdLight], hint: "Keyboard backlight: click for the next level" },
        keyboard: { group: "System", label: "Keyboard", glyph: "\u{F030C}", status: Osk.visible ? "Shown" : "Hidden", hint: "On-screen keyboard" },
        touchpad: { group: "System", label: "Touchpad", glyph: Inputs.touchpad ? "\u{F0E40}" : "\u{F0E41}", status: Inputs.touchpad ? "On" : "Off", hint: "Back on at the next login" },
        touchscreen: { group: "System", label: "Touch", glyph: "\u{F0741}", status: Inputs.touchscreen ? "On" : "Off", hint: "Touchscreen and pen; back on at the next login" },
        record: { group: "Tools", label: "Record", glyph: "\u{F044A}", status: Sys.recording ? "Recording" : "Off", hint: "The screen under the mouse (Super+Alt+R)" },
        screenshot: { group: "Tools", label: "Screenshot", glyph: "\u{F0100}", action: true, status: "", hint: "Opens the screenshot tool" },
        colorpicker: { group: "Tools", label: "Colour", glyph: "\u{F020A}", action: true, status: "", hint: "Pick a colour on screen and copy it" },
        mission: { group: "Tools", label: "Windows", glyph: "\u{F0570}", action: true, status: "", hint: "Every window at a glance" },
        darkmode: { group: "Screen", label: "Dark mode", glyph: "\u{F050E}", status: Theme.light ? "Light" : "Dark", hint: "Every theme in its light or dark version" },
        floatall: { group: "System", label: "Floating", glyph: Config.windows.floatAll ? "\u{F05B2}" : "\u{F056E}", status: Config.windows.floatAll ? "On" : "Tiling",
                    hint: "New windows open floating instead of tiled" },
        micmute: { group: "Sound", label: "Microphone", glyph: Sys.source?.audio?.muted ? "\u{F036D}" : "\u{F036C}",
                   status: !Sys.source ? "None" : Sys.source.audio?.muted ? "Muted" : "On", hint: "Mute or unmute the microphone" },
        airplane: { group: "Connections", label: "Airplane", glyph: "\u{F001D}", status: cc.airplane ? "On" : "Off", hint: "Wi-Fi and Bluetooth off together (on again together)" },
        clipboard: { group: "Tools", label: "Clipboard", glyph: "\u{F014C}", action: true, status: "", hint: "What you copied (Super+V)" },
        ocr: { group: "Tools", label: "Text", glyph: "\u{F0A3B}", action: true, status: "", hint: "Copy text from the screen: drag over it" },
        emoji: { group: "Tools", label: "Emoji", glyph: "\u{F0785}", action: true, status: "", hint: "Pick an emoji to paste" }
    })
    // airplane: both radios off (one without an adapter counts as off)
    readonly property bool airplane: !Networking.wifiEnabled && !(Sys.adapter?.enabled ?? false)
    readonly property bool monitorHere: Hyprland.monitors.values.some(m => m.name === Machine.switchOutput)

    // what the sections share while the panel is open (folded-out list, Wi-Fi password, tooltip); flyouts have their own
    readonly property PanelState view: PanelState { popup: surface }
    readonly property QtObject surface: QtObject { readonly property bool open: cc.open; function hide() { IslandState.close() } }   // what PanelState calls the panel
    property int kbdLight: 0           // 0-3
    property date now: new Date()

    readonly property string style: Config.controlCenter.style || "panel"
    readonly property int customWidth: Config.controlCenter.width ? Math.round(Config.controlCenter.width * Math.max(1, Theme.fontScale)) : Theme.panelWidth   // larger text needs a wider panel
    readonly property int gap: style === "compact" ? Math.max(4, Theme.ccGap - 3) : Theme.ccGap   // between tiles
    readonly property int pad: style === "compact" ? Math.max(6, Theme.ccPad - 4) : Theme.ccPad   // panel padding

    function toggle(from) { IslandState.toggle("controlcenter", from) }
    function showSection(name) { if (!open) IslandState.open("controlcenter"); view.expanded = name }   // a bar item opens its own part
    // the bell / Super+N: open (or close) scrolled down to the notifications
    function toggleNotifications() { NotificationCenter.toggle() }   // old entry point; notifications have their own panel

    // One tooltip for the whole panel, drawn above the scroll area so it is never clipped
    function hint(item, text) { view.hint(item, text) }
    function unhint(item) { view.unhint(item) }
    function hide() { IslandState.close() }

    GlobalShortcut { appid: "hyprism"; name: "controlcenter"; description: "Control Center"; onPressed: cc.toggle() }
    IpcHandler {
        target: "controlcenter"
        function toggle(): void { cc.toggle() }
        function close(): void { if (cc.open) IslandState.close() }
        function edit(): void { if (!cc.open) cc.toggle(); cc.edit() }   // open, ready to be arranged
        // open with a list showing: wifi, bt, focus, caffeine, phone, out (sound), in (microphone), screen
        function expand(name: string): void { cc.showSection(name) }
    }

    onOpenChanged: opened(open)
    function opened(visible) {
        if (Sys.wifi) Sys.wifi.scannerEnabled = visible
        if (visible) {
            Sys.readBrightness(); Hyprland.refreshMonitors(); kbdRead.running = Machine.kbdDevice !== ""; now = new Date()
            Notifications.now = new Date()
        }
        else { view.reset(); view.editing = false; undos = [] }
        Actions.watch("controlcenter", visible)
        Phone.watch(visible)
    }

    Process {
        id: kbdRead
        command: ["brightnessctl", "-m", "-d", Machine.kbdDevice]   // asus::kbd_backlight,leds,1,33%,3
        stdout: StdioCollector { onStreamFinished: cc.kbdLight = parseInt(text.split(",")[2]) || 0 }
    }
    Timer { interval: 30000; repeat: true; running: cc.open; onTriggered: cc.now = new Date() }

    function setKbd(level) {
        kbdLight = level
        Quickshell.execDetached(["brightnessctl", "-q", "-d", Machine.kbdDevice, "set", String(level)])
    }

}
