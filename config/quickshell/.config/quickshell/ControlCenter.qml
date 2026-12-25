pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Control Center, opened beside its bar item (the quick-settings item, Super+C,
// `qs ipc call controlcenter toggle`): one panel, most used first.
//   large tiles (Wi-Fi, Bluetooth) · a Screen card (brightness, DDC monitors) · a Sound card (output, microphone) · small buttons (Focus, Night Light,
//   Caffeine, Record, Screenshot ...) · media (while something plays) · power mode · a footer with the battery,
//   Arrange, Settings, Lock and Power. Notifications have their own panel (NotificationCenter.qml).
// Any tile can be large or small (Settings > Control Center drags it between the two): `items` describes each
// one once and both shapes draw from it. A tile's icon (or a click on a small one) toggles it; a large tile's
// body or a small one's chevron (right-click) opens its list underneath.
// The layout lives in ControlCenterBody.qml, so Settings shows the same body as a live preview. Each section is
// a ControlCenter<Section>.qml (Connections, Toggles, Media, Sliders, Power); tiles and rows are ControlCenter<Block>.qml.
// Sections read the system from services (Sys, PowerMode, Sensors) and their panel's state from `host`
// (a PanelState), so the same section also works in a bar item's flyout (Flyouts.qml).
Singleton {
    id: cc

    readonly property bool open: IslandState.view === "controlcenter"
    property bool edited: false   // its Settings page is open and draws the panel
    // ---- layout (Settings > Control Center): order of sections and tiles, and what's hidden ----
    // `tiles` (large) and `toggles` (small) share their ids: an id sits in one of the two
    readonly property var defaults: ({
        sections: ["connections", "screen", "audio", "toggles", "media", "power"],
        tiles: cards ? ["wifi", "bt", "focus", "caffeine"] : ["wifi", "bt"],   // cards: four on the top block
        sliders: ["sound", "mic"],   // the Sound card's rows
        toggles: (cards ? ["nightlight"] : ["focus", "nightlight", "caffeine"]).concat(["phone", "darkmode", "floatall", "micmute", "airplane", "monitor", "keylight", "keyboard", "touchpad", "touchscreen", "record", "screenshot", "clipboard", "ocr", "emoji", "colorpicker", "mission"]
                 .concat(userTiles.map(a => "action:" + a.id)))
    })
    // your actions shown here (Settings > Actions, "Control Center"): small tiles after the built-in ones, "action:<id>"
    readonly property var userTiles: Actions.user.filter(a => (a.showIn ?? []).includes("controlcenter") && !Actions.builtinIds.includes(a.id))
    // the saved order (of `cfg`: the settings); anything never saved goes to its default
    // group, at its default place
    function order(group, cfg) {
        cfg = cfg ?? Config.controlCenter
        const shared = group === "tiles" || group === "toggles"
        const known = shared ? defaults.tiles.concat(defaults.toggles) : defaults[group]
        const out = Array.from(cfg[group] ?? []).filter((id, i, all) => known.includes(id) && all.indexOf(id) === i)
        const elsewhere = shared ? Array.from(cfg[group === "tiles" ? "toggles" : "tiles"] ?? []) : []
        defaults[group].forEach((id, i) => { if (!out.includes(id) && !elsewhere.includes(id)) out.splice(Math.min(i, out.length), 0, id) })
        return out
    }
    // A tile runs a registry action (Actions.qml): its id, or the one named here where they differ
    readonly property var actionIds: ({ wifi: "wifi-toggle", record: "record-toggle", monitor: "monswitch", mission: "overview",
                                        screenshot: "shot", colorpicker: "picker" })
    function actionOf(id) { return Actions.get(id.startsWith("action:") ? id.slice(7) : (actionIds[id] ?? id)) }
    // a section shows when it has something to show; a tile when its action is offered here (its `when`)
    function available(id) { return id === "media" ? Sys.player !== null : !items[id] || Actions.available(actionOf(id)) }
    function isOn(id) { return Actions.isOn(actionOf(id)) }
    // a button closes the panel first (it opens a picker or another panel); a toggle leaves it open
    function activate(id) {
        const a = actionOf(id)
        if (a?.kind !== "toggle") hide()
        if (a) Actions.run(a.id)
    }
    function shown(group) { return order(group).filter(id => !Config.controlCenter.hidden.includes(id) && available(id)) }
    readonly property var shownSections: shown("sections")
    function shows(id) { return shownSections.includes(id) }
    readonly property var shownTiles: shown("tiles")
    readonly property var shownToggles: shown("toggles")
    readonly property var shownSliders: shown("sliders")

    // ---- cards: the large tiles, the volume and the brightness share one block (ControlCenterBlock) ----
    readonly property var blockSections: ["connections", "audio", "screen"]
    // the large tiles were switched off (or never arranged since they moved into the block): the first four tiles with a
    // list stand in for them, block first. Any move in Settings writes this down as it is drawn
    readonly property bool unarranged: cards && Config.controlCenter.hidden.includes("connections")
    readonly property int blockMax: 4   // more large tiles than this join the round ones
    readonly property var split: {
        if (!cards) return { tiles: shownTiles, toggles: shownToggles }
        if (!unarranged) return { tiles: shownTiles.slice(0, blockMax), toggles: shownTiles.slice(blockMax).concat(shownToggles) }
        const large = shownToggles.filter(id => items[id]?.list !== undefined).slice(0, blockMax)
        return { tiles: large, toggles: shownToggles.filter(id => !large.includes(id)) }
    }
    // the microphone has its own upright slider; else it waits behind the volume's arrow
    readonly property bool micBeside: cards && shows("audio") && shownSliders.includes("mic") && !(shownSliders.includes("sound") && Array.from(Config.controlCenter.folded ?? []).includes("sound"))
    // the block from left to right: "connections" (the large tiles), "sound", "mic", "screen"
    readonly property var blockParts: {
        const l = order("sections").filter(x => blockSections.includes(x))
        if (unarranged) l.sort((a, b) => (b === "connections") - (a === "connections"))
        return l.reduce((out, x) => out.concat(x === "connections" ? (split.tiles.length > 0 ? [x] : [])
                                             : x === "screen" ? (shows(x) && Sys.brightness >= 0 ? [x] : [])
                                             : shows(x) ? shownSliders.filter(p => p === "sound" || micBeside) : []), [])
    }
    // the panel's rows from top to bottom, hidden ones too (cards: "block" stands for its three sections)
    readonly property var allRows: {
        const l = order("sections").map(x => cards && blockSections.includes(x) ? "block" : x).filter((x, i, all) => all.indexOf(x) === i)
        return unarranged ? ["block"].concat(l.filter(x => x !== "block")) : l
    }
    // the editor in Settings also shows Media while nothing plays
    function rowShown(id, editing) {
        return id === "block" ? blockParts.length > 0 || shows("screen") : editing && id === "media" ? !Config.controlCenter.hidden.includes(id) : shows(id)
    }

    // sections and sliders, for the editor in Settings > Control Center (tiles describe themselves in `items`)
    readonly property var itemInfo: ({
        connections: { label: "Large tiles", glyph: "\u{F0570}", group: "tiles", about: "Each with what it is doing" },
        screen: { label: "Screen", glyph: "\u{F00DF}", about: "Brightness, and other screens when there are any" },
        audio: { label: "Sound", glyph: "\u{F057E}", group: "sliders", about: "The volume and the microphone, each with its devices" },
        toggles: { label: cards ? "Round buttons" : "Buttons", glyph: "\u{F0176}", group: "toggles", about: "Click one to switch it" },
        media: { label: "Media", glyph: "\u{F075A}", about: "Only while something plays" },
        power: { label: "Power mode", glyph: "\u{F0079}", about: "Silent, Balanced or Performance" },
        block: { label: "Tiles and sliders", glyph: "\u{F0570}", about: "The large tiles beside the volume and the brightness" },
        sound: { label: cards ? "Volume" : "Output", glyph: "\u{F057E}" },
        mic: { label: "Microphone", glyph: "\u{F036C}" }
    })
    function info(id) { return itemInfo[id] ?? items[id] ?? { label: id, glyph: "" } }

    // Every tile, once: what it shows (glyph, label, status) and which list it opens (`list`: a ControlCenterDrops
    // name). Whether it's on and what a click does come from its action (actionOf); `action` tiles are never "on".
    readonly property var items: Object.assign({
        wifi: { label: "Wi-Fi", glyph: Networking.wifiEnabled ? "\u{F05A9}" : "\u{F05AA}", list: "wifi",
                status: !Networking.wifiEnabled ? "Off" : (Sys.wifi?.networks.values.find(n => n.connected)?.name ?? "Not connected") },
        bt: { label: "Bluetooth", glyph: Sys.adapter?.enabled ? "\u{F00AF}" : "\u{F00B2}", list: "bt",
              status: !Sys.adapter ? "Unavailable" : !Sys.adapter.enabled ? "Off"
                    : (Sys.adapter.devices.values.filter(d => d.connected).map(d => d.name).join(", ") || "On") },
        focus: { label: Focus.mode?.name ?? "Focus", glyph: Focus.mode?.icon || "\u{F0594}", status: Focus.status, list: "focus",
                 hint: "Focus modes and Do Not Disturb: click to switch, the arrow for the modes" },
        nightlight: { label: "Night Light", glyph: "\u{F0599}",
                      status: ({ off: "Off", on: "On", sun: "Sunset to sunrise", schedule: `${Config.nightLight.from}–${Config.nightLight.to}` })[Config.nightLight.mode] },
        phone: { label: "Phone", glyph: Phone.glyph, list: "phone", status: Phone.status, hint: "Your phone through KDE Connect: battery, ring, send files" },
        caffeine: { label: "Caffeine", glyph: "\u{F0176}", list: "caffeine", status: Caffeine.remaining(cc.now.getTime()), hint: "Keeps the screen awake" },
        monitor: { label: "Monitor", glyph: "\u{F0379}", status: cc.monitorHere ? "Here" : "Other PC",
                   hint: cc.monitorHere ? "Shared monitor shows this computer: click to hand it over" : "Shared monitor shows the other computer: click to take it back" },
        keylight: { label: "Key light", glyph: cc.kbdLight > 0 ? "\u{F0E5B}" : "\u{F0E5A}",
                    status: ["Off", "Low", "Medium", "High"][cc.kbdLight], hint: "Keyboard backlight: click for the next level" },
        keyboard: { label: "Keyboard", glyph: "\u{F030C}", status: Osk.visible ? "Shown" : "Hidden", hint: "On-screen keyboard" },
        touchpad: { label: "Touchpad", glyph: Inputs.touchpad ? "\u{F0E40}" : "\u{F0E41}", status: Inputs.touchpad ? "On" : "Off", hint: "Back on at the next login" },
        touchscreen: { label: "Touch", glyph: "\u{F0741}", status: Inputs.touchscreen ? "On" : "Off", hint: "Touchscreen and pen; back on at the next login" },
        record: { label: "Record", glyph: "\u{F044A}", status: Sys.recording ? "Recording" : "Off", hint: "The screen under the mouse (Super+Alt+R)" },
        screenshot: { label: "Screenshot", glyph: "\u{F0100}", action: true, status: "", hint: "Opens the screenshot tool" },
        colorpicker: { label: "Colour", glyph: "\u{F020A}", action: true, status: "", hint: "Pick a colour on screen and copy it" },
        mission: { label: "Windows", glyph: "\u{F0570}", action: true, status: "", hint: "Every window at a glance" },
        darkmode: { label: "Dark mode", glyph: "\u{F050E}", status: Theme.light ? "Light" : "Dark", hint: "Every theme in its light or dark version" },
        floatall: { label: "Floating", glyph: Config.windows.floatAll ? "\u{F05B2}" : "\u{F056E}", status: Config.windows.floatAll ? "On" : "Tiling",
                    hint: "New windows open floating instead of tiled" },
        micmute: { label: "Microphone", glyph: Sys.source?.audio?.muted ? "\u{F036D}" : "\u{F036C}",
                   status: !Sys.source ? "None" : Sys.source.audio?.muted ? "Muted" : "On", hint: "Mute or unmute the microphone" },
        airplane: { label: "Airplane", glyph: "\u{F001D}", status: cc.airplane ? "On" : "Off", hint: "Wi-Fi and Bluetooth off together (on again together)" },
        clipboard: { label: "Clipboard", glyph: "\u{F014C}", action: true, status: "", hint: "What you copied (Super+V)" },
        ocr: { label: "Text", glyph: "\u{F0A3B}", action: true, status: "", hint: "Copy text from the screen: drag over it" },
        emoji: { label: "Emoji", glyph: "\u{F0785}", action: true, status: "", hint: "Pick an emoji to paste" }
    }, userTiles.reduce((m, a) => { m["action:" + a.id] = {
        label: a.name, glyph: a.icon || "\u{F0E7}", action: a.kind !== "toggle",
        status: a.kind === "toggle" ? (Actions.isOn(a) ? "On" : "Off") : "", hint: a.description || Actions.summary(a) }; return m }, {}))
    // airplane: both radios off (one without an adapter counts as off)
    readonly property bool airplane: !Networking.wifiEnabled && !(Sys.adapter?.enabled ?? false)
    readonly property bool monitorHere: Hyprland.monitors.values.some(m => m.name === Machine.switchOutput)

    // what the sections share while the panel is open (folded-out list, Wi-Fi password, tooltip); flyouts have their own
    readonly property PanelState view: PanelState { popup: surface }
    readonly property QtObject surface: QtObject { readonly property bool open: cc.open; function hide() { IslandState.close() } }   // what PanelState calls the panel
    property int kbdLight: 0           // 0-3
    property date now: new Date()

    readonly property string style: Config.controlCenter.style || "panel"
    // the theme's structure (theme.json popup.layout): cards (Lumen: soft cards, pill sliders), bento (Poster: tiles of
    // different sizes with hard shadows), hud (Monolith: `// sound` headers, ascii meters, `[x] wifi` lines)
    readonly property string layout: Theme.current.popup?.layout ?? "cards"
    readonly property bool cards: layout === "cards"
    readonly property bool bento: layout === "bento"
    readonly property bool hud: layout === "hud"
    readonly property int inset: hud ? 0 : Theme.ccInset   // a tile's sides to its content; the hud has no tile, so none
    readonly property string textFont: hud ? Theme.monoFont : Theme.font   // body text: the hud reads in mono
    readonly property int customWidth: Config.controlCenter.width ? Math.round(Config.controlCenter.width * Math.max(1, Theme.fontScale)) : Theme.panelWidth   // larger text needs a wider panel
    readonly property int gap: style === "compact" ? Math.max(4, Theme.ccGap - 3) : Theme.ccGap   // between tiles
    readonly property int pad: style === "compact" ? Math.max(6, Theme.ccPad - 4) : Theme.ccPad   // panel padding
    readonly property int groupGap: style === "compact" ? gap : Theme.ccGroupGap                 // between sections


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
        // open with a dropdown showing: wifi, bt, caffeine, out (sound), in (microphone)
        function expand(name: string): void { cc.showSection(name) }
    }

    onOpenChanged: opened(open)
    function opened(visible) {
        if (Sys.wifi) Sys.wifi.scannerEnabled = visible
        if (visible) {
            Sys.readBrightness(); Hyprland.refreshMonitors(); kbdRead.running = Machine.kbdDevice !== ""; now = new Date()
            Notifications.now = new Date()
        }
        else view.reset()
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

    readonly property int panelRadius: style === "compact" ? Theme.radiusLarge : style === "borderless" ? Theme.radius : Theme.radiusPanel
}
