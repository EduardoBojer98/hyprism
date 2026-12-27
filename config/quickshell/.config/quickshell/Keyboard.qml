pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// Keyboard layouts: the ones set in Settings > Keyboard (Hyprland's kb_layout /
// kb_variant), the active one, and the bar's dropdown to switch between them.
//   Keyboard.short ("US") · Keyboard.layouts · Keyboard.use(i) · `qs ipc call keyboard toggle`
//   Keyboard.keys: the letters on each layout's three letter rows, then its number row, for the pictures
//   Keyboard.boards: the keyboards connected now; Keyboard.board is the one the pictures in Settings draw (KeyMap)
//   Keyboard.catalog: every layout and variant xkb knows, for Settings to add from
Singleton {
    id: root

    readonly property bool open: IslandState.view === "keyboard"
    property var layouts: []          // [{ code: "rs", variant: "latin", name: "Serbian (Latin)" }]
    property int active: 0
    readonly property string short: (layouts[active]?.code ?? "us").toUpperCase()
    property var catalog: []          // [{ code, variant, name }], layouts first, then variants
    // a key's name for people: "XF86KbdBrightnessUp" is "Keyboard Brightness Up"
    readonly property var keyNames: ({ XF86Launch1: "ROG key", XF86Launch3: "Aura key", XF86Launch4: "Fan key", XF86TouchpadToggle: "Touchpad key", XF86Display: "Screen key" })
    function keyName(key) { return keyNames[key] ?? key.replace(/^XF86(Mon(?=[A-Z]))?/, "").replace(/^Kbd/, "Keyboard").replace(/([a-z])([A-Z])/g, "$1 $2") }
    function nameOf(code, variant) { return catalog.find(c => c.code === code && c.variant === (variant ?? ""))?.name ?? (code.toUpperCase() + (variant ? ` (${variant})` : "")) }

    // Caps Lock and Num Lock: on when any keyboard has them on (Hyprland keeps them per keyboard). Read at
    // start and whenever Hyprland reports one of the keys (binds.lua: pass-through binds call
    // `qs ipc call keyboard locks`), never on a timer.
    property bool capsLock: false
    property bool numLock: false
    property bool locksKnown: false   // false until the first read: changes before it are the start state, not news
    function readLocks() { lockReader.running = false; lockReader.running = true }
    Timer { id: lockLater; interval: 60; onTriggered: root.readLocks() }   // the state changes just after the key
    Process {
        id: lockReader
        running: true
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                let kbs
                try { kbs = JSON.parse(text).keyboards ?? [] } catch (e) { return }
                root.capsLock = kbs.some(k => k.capsLock === true)
                root.numLock = kbs.some(k => k.numLock === true)
                root.locksKnown = true
            }
        }
    }

    function toggle(from) { IslandState.toggle("keyboard", from) }
    onOpenChanged: if (open) { refresh(); readKeys(true) }
    function refresh() { reader.running = false; reader.running = true }
    Timer { id: retry; interval: 1000; onTriggered: root.refresh() }
    function use(i) { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(i)]); active = i }

    // the active layout changes with the Alt+Shift toggle too; the list changes when Settings reloads Hyprland
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "activelayout" || event.name === "configreloaded") { root.refresh(); boardsLater.restart() } }
    }

    // main keyboard from hyprctl, then each layout's full name from xkb's own list
    Process {
        id: reader
        running: true
        command: ["sh", "-c", "hyprctl -j devices; echo '--'; awk '/^! layout/{s=1;next} /^! variant/{s=2;next} /^!/{s=0} s==1{c=$1; $1=\"\"; print \"L\", c, $0} s==2{v=$1; sub(\":\",\"\",$2); c=$2; $1=$2=\"\"; print \"V\", c\"(\"v\")\", $0}' /usr/share/X11/xkb/rules/evdev.lst"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [json, names] = text.split("\n--\n")
                let kb
                // while Hyprland reloads its config, hyprctl can answer with something that isn't JSON: ask again
                try { const d = JSON.parse(json); kb = d.keyboards.find(k => k.main) ?? d.keyboards[0] } catch (e) { retry.restart(); return }
                if (!kb) return
                root.devices = JSON.parse(json).keyboards.map(k => ({ name: k.name, layout: k.layout, variant: k.variant ?? "" }))
                const lookup = {}, catalog = []
                for (const l of (names ?? "").split("\n")) {
                    const m = l.match(/^([LV]) (\S+)\s+(.*)$/)
                    if (!m) continue
                    lookup[m[2]] = m[3].trim()
                    const v = m[2].match(/^(\w+)\((.+)\)$/)   // "rs(latin)"
                    catalog.push({ code: v ? v[1] : m[2], variant: v ? v[2] : "", name: m[3].trim() })
                }
                if (catalog.length) root.catalog = catalog
                const codes = kb.layout.split(","), variants = (kb.variant ?? "").split(",")
                root.layouts = codes.map((c, i) => {
                    const v = variants[i] ?? ""
                    return { code: c, variant: v, name: lookup[v ? `${c}(${v})` : c] ?? c.toUpperCase() }
                })
                root.active = Math.max(0, kb.active_layout_index ?? 0)
            }
        }
    }

    // The keyboards connected now (`keyboards`), read again when an input device comes or goes, when Hyprland reports a
    // layout, and when a picture opens. The one drawn: your pick, else a keyboard you plugged in, else the
    // built-in one; a receiver comes last, as it may only serve a mouse.
    property var boards: []           // [{ id, name, slug, where, hotkeys, size, form }]
    // one besides the laptop's own; a receiver doesn't count, as it may only serve a mouse
    readonly property bool external: boards.some(b => b.where === "usb" || b.where === "bluetooth")
    property var devices: []          // [{ name, layout, variant }], each keyboard as Hyprland has it
    property string pickedBoard: ""   // an id, until the shell restarts
    readonly property var board: boards.find(b => b.id === pickedBoard) ?? boards.find(b => b.where === "usb" || b.where === "bluetooth")
                                 ?? boards.find(b => b.where === "builtin") ?? boards[0] ?? null
    function boardName(b) { return b.where === "builtin" ? "This laptop" : b.name }
    // its size and the shape of its keys: as picked in Settings > Keyboard, else what is known of it (`keyboards`), else a guess
    // shortcut: guessed from the first layout; these countries' keyboards have the wide Enter key
    readonly property var wideEnter: ["us", "pl", "cn", "tw", "kr", "th", "vn", "ph", "in", "id", "my"]
    function shapeOf(b) {
        const code = specOf(b, 0).split(":")[0]
        return Object.assign({ size: b?.size || (!b || b.where === "builtin" ? "laptop" : "full"),
                               form: b?.form || (wideEnter.includes(code) ? "ansi" : code === "jp" ? "jis" : code === "br" ? "abnt" : "iso") }, b ? Config.input.boards[b.id] : null)
    }
    // the layout it types as `i`: its own where Hyprland has one set for it
    function specOf(b, i) {
        const d = b ? devices.find(x => x.name === b.slug || x.name.replace(/-\d+$/, "") === b.slug) : null
        if (!d) return specs[i] ?? specs[0] ?? "us"
        const codes = d.layout.split(","), at = i < codes.length ? i : 0, v = d.variant.split(",")[at]
        return codes[at] + (v ? ":" + v : "")
    }
    function readBoards() { boardReader.running = false; boardReader.running = true }
    Timer { id: boardsLater; interval: 300; onTriggered: root.readBoards() }   // several come at once
    Process {
        id: boardReader
        running: true
        command: ["keyboards"]
        stdout: StdioCollector { onStreamFinished: { try { root.boards = JSON.parse(text) } catch (e) { console.warn("keyboards: " + e) } } }
    }

    Process {   // Hyprland says nothing when one is unplugged
        running: true
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=input"]
        stdout: SplitParser { onRead: line => { if (/ (add|remove) /.test(line)) boardsLater.restart() } }
    }

    // each layout's [row, row, row, numbers] in the order of `layouts`; null while unknown (the dropdown then has no picture).
    // Kept per layout once read: the list can change and change back within a moment (a virtual keyboard comes and goes).
    readonly property var specs: layouts.map(l => l.code + (l.variant ? ":" + l.variant : ""))   // "rs:latin"
    property var letters: ({})
    readonly property var keys: specs.map(s => letters[s] ?? null)
    readonly property var wanted: {   // and the ones a keyboard has of its own
        const all = new Set(specs)
        for (const d of devices) d.layout.split(",").forEach((c, i) => { const v = d.variant.split(",")[i]; all.add(c + (v ? ":" + v : "")) })
        return Array.from(all)
    }
    onWantedChanged: readKeys()
    function keep(names, rows) {
        const all = Object.assign({}, letters)
        names.forEach((s, i) => all[s] = rows[i] ?? null)
        letters = all
    }
    function readKeys(again) {   // again: also those that failed (an update links the script after the shell reloads)
        const missing = wanted.filter(s => again ? !letters[s] : !(s in letters))
        if (keyReader.running || !missing.length) return
        keep(missing, [])   // asked once until the next opening, also when it fails
        keyReader.asked = missing
        keyReader.running = true
    }
    Process {
        id: keyReader
        property var asked: []
        command: ["layout-keys", ...asked]
        onRunningChanged: if (!running) root.readKeys()   // layouts added meanwhile
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.keep(keyReader.asked, JSON.parse(text))
                } catch (e) { console.warn("layout-keys: " + e) }
            }
        }
    }

    GlobalShortcut { appid: "hyprism"; name: "keyboard-locks"; description: "Lock keys note"; onReleased: lockLater.restart() }
    IpcHandler {
        target: "keyboard"
        function toggle(): void { root.toggle() }
        function locks(): string { lockLater.restart(); return JSON.stringify({ caps: root.capsLock, num: root.numLock }) }
    }
}
