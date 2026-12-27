pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import "WidgetGrid.js" as Grid
import "WidgetSums.js" as Sums

// The widget panel: tiles that slide in at a side of the screen (Super+D, the bar's and the dock's Widgets button, a hot
// corner, `qs ipc call widgets toggle`), or that live on the desktop behind the windows and come to the front the same way.
// This is the list of widgets and what is on the panel; WidgetPanel.qml draws it, Settings > Widgets the same tiles.
// To add a widget: a file widgets/<id>.qml (a WidgetBody) and a row in `all`.
Singleton {
    id: root
    // sizes: columns x rows of the panel's four columns; the first is the one it is added in. tone: the light it stands in
    readonly property var groups: ["Today", "Get things done", "Quick access", "Fun", "This computer", "Code"]
    readonly property var all: ({
        weather:    { name: "Weather", glyph: "\u{F0595}", tone: Theme.hue(205), group: "Today", sizes: ["4x2", "1x1", "2x1", "2x2", "4x4", "4x6"], about: "The sky now, the hours and the days ahead" },
        clock:      { name: "Clock", glyph: "\u{F0954}", tone: Theme.hue(250), group: "Today", sizes: ["2x2", "1x1", "2x1", "4x2", "4x4"], about: "A dial, or large figures that take the colour of the hour" },
        calendar:   { name: "Calendar", glyph: "\u{F00ED}", tone: Theme.hue(355), group: "Today", sizes: ["2x2", "1x1", "4x2", "4x4", "4x6"], about: "Today, the month, and what comes next" },
        worldclock: { name: "World clock", glyph: "\u{F01E7}", tone: Theme.hue(230), group: "Today", sizes: ["4x2", "4x4"], about: "The time in up to four places" },
        countdown:  { name: "Countdown", glyph: "\u{F06B4}", tone: Theme.hue(325), group: "Today", sizes: ["2x2", "2x1", "4x2"], about: "The days left until something you look forward to" },
        todo:       { name: "To-do", glyph: "\u{F0139}", tone: Theme.hue(150), group: "Get things done", sizes: ["4x2", "2x2", "4x4", "4x6"], about: "A short list to tick off" },
        habits:     { name: "Habits", glyph: "\u{F04CE}", tone: Theme.hue(28), group: "Get things done", sizes: ["4x2", "2x2", "4x4"], about: "What you want to do every day, and how long you have kept it up" },
        timer:      { name: "Timer", glyph: "\u{F051B}", tone: Theme.hue(18), group: "Get things done", sizes: ["2x2", "1x1", "4x2"], about: "Counts down and rings, also with the panel closed" },
        notes:      { name: "Notes", glyph: "\u{F09ED}", tone: Theme.hue(48), group: "Get things done", sizes: ["2x2", "4x2", "4x4"], about: "A sheet of paper for anything" },
        apps:       { name: "Apps", glyph: "\u{F003B}", tone: Theme.hue(265), group: "Quick access", sizes: ["4x1", "2x2", "4x2"], about: "Your favourite apps, one click away" },
        controls:   { name: "Quick controls", glyph: "\u{F0A19}", tone: Theme.hue(160), group: "Quick access", sizes: ["4x2", "2x2", "4x1"], about: "Wi-Fi, Bluetooth, Night Light and more, with volume and brightness" },
        clipboard:  { name: "Clipboard", glyph: "\u{F014C}", tone: Theme.hue(190), group: "Quick access", sizes: ["4x2", "4x4"], about: "What you copied last; click to copy it again" },
        files:      { name: "Recent files", glyph: "\u{F01DA}", tone: Theme.hue(215), group: "Quick access", sizes: ["4x2", "4x4"], about: "The newest files in Downloads, or in a folder you choose" },
        media:      { name: "Now playing", glyph: "\u{F075A}", tone: Theme.hue(335), group: "Fun", sizes: ["4x2", "2x2", "4x1", "4x4"], about: "The cover, the track and its controls" },
        photos:     { name: "Photos", glyph: "\u{F02E9}", tone: Theme.hue(290), group: "Fun", sizes: ["2x2", "4x2", "2x4", "4x4"], about: "Pictures from a folder of yours, a new one every few minutes" },
        system:     { name: "System", glyph: "\u{F035B}", tone: Theme.hue(160), group: "This computer", sizes: ["4x2", "1x1", "2x2", "4x4", "4x6"], about: "Processor, memory, graphics, and the busiest apps" },
        battery:    { name: "Batteries", glyph: "\u{F0079}", tone: Theme.hue(135), group: "This computer", sizes: ["4x1", "1x1", "2x2", "4x2"], about: "This computer, Bluetooth devices and your phone" },
        network:    { name: "Network", glyph: "\u{F05A9}", tone: Theme.hue(200), group: "This computer", sizes: ["4x2", "2x1", "2x2"], about: "The connection and its speed" },
        storage:    { name: "Storage", glyph: "\u{F02CA}", tone: Theme.hue(275), group: "This computer", sizes: ["2x2", "1x1", "4x2"], about: "How full your disks are" },
        agents:     { name: "Coding agents", glyph: "\u{F06A9}", tone: Theme.hue(16), group: "Code", sizes: ["4x2", "4x4"], about: "Which session needs you, and your plan" },
        github:     { name: "GitHub activity", glyph: "\u{F02A4}", tone: Theme.hue(140), group: "Code", sizes: ["4x2", "2x2"], about: "Your contributions, day by day" }
    })
    readonly property var sizes: { const o = {}; for (const id of Object.keys(all)) o[id] = all[id].sizes; return o }
    readonly property int columns: 4
    function sizeName(size) { return size.replace("x", " \u00D7 ") }   // "4 × 2": columns by rows
    readonly property var saved: Grid.clean(Config.widgets.items, sizes)          // "id:WxH", in order
    readonly property var unused: Object.keys(all).filter(id => !saved.some(k => Grid.idOf(k) === id))
    readonly property var grid: Grid.pack(saved, columns)
    function idOf(key) { return Grid.idOf(key) }
    function sizeOf(id) { const k = saved.find(k => Grid.idOf(k) === id); return k ? Grid.sizeOf(k) : all[id].sizes[0] }
    function save(list) { Config.set("widgets", "items", list) }
    function add(id) { if (unused.includes(id)) save(saved.concat([id + ":" + all[id].sizes[0]])) }
    function remove(id) { save(saved.filter(k => Grid.idOf(k) !== id)) }
    function resize(id, size) { save(saved.map(k => Grid.idOf(k) === id ? id + ":" + size : k)) }
    // a ready-made panel (Settings > Widgets), in place of what is on it
    readonly property var sets: [
        { name: "Everyday", about: "Weather, the day and your music", items: ["weather:4x4", "clock:2x2", "calendar:2x2", "media:4x2", "apps:4x1", "battery:4x1"] },
        { name: "Focus", about: "What to do, and time to do it", items: ["clock:4x2", "todo:4x4", "timer:2x2", "countdown:2x2", "habits:4x2"] },
        { name: "Workshop", about: "The computer and your code", items: ["system:4x4", "network:2x2", "storage:2x2", "agents:4x2", "github:4x2", "clipboard:4x2"] }
    ]
    function stepSize(id, by) { const s = bySize(id), to = s[s.indexOf(sizeOf(id)) + by]; if (to) resize(id, to) }
    function bySize(id) { return all[id].sizes.slice().sort((a, b) => Sums.area(a) - Sums.area(b)) }
    function nextSize(id) { const s = all[id].sizes; resize(id, s[(s.indexOf(sizeOf(id)) + 1) % s.length]) }
    function nudge(id, by) {
        const i = saved.findIndex(k => Grid.idOf(k) === id), other = saved[i + by]
        if (i >= 0 && other) save(Grid.move(saved, id, Grid.idOf(other)))
    }

    property bool open: false
    property bool editing: false
    property var screen: null
    readonly property QtObject claimer: QtObject { function dismiss() { root.close() } }
    // another menu or panel opened: this one closes
    Connections { target: Popups; function onClaimed(o) { if (o !== root.claimer && root.open) root.close() } }
    function show(screenName, edit) {
        const name = screenName || Hyprland.focusedMonitor?.name
        screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
        editing = edit === true
        open = true
        Popups.claim(claimer)
    }
    function close() { open = false; editing = false; Popups.release(claimer) }
    function toggle(screenName) { if (open) close(); else show(screenName) }

    // on the desktop: a panel of its own on its screen, or on each, that stays behind the windows; called there, that one
    // comes to the front
    readonly property bool pinned: Config.widgets.place === "desktop"
    readonly property bool everywhere: Config.widgets.screen === "all"
    readonly property var home: Quickshell.screens.find(s => Config.widgets.screen !== "" && Displays.matches(Config.widgets.screen, s))
                                ?? Quickshell.screens.find(s => Machine.realScreen(s.name)) ?? Quickshell.screens[0]
    readonly property var homes: !pinned ? [] : everywhere ? Quickshell.screens.filter(s => Machine.realScreen(s.name)) : [home]
    WidgetPanel { raised: root.open && !root.homes.includes(root.screen) }
    Variants {
        model: root.homes
        WidgetPanel { required property var modelData; pinned: true; home: modelData; raised: root.open && root.screen === modelData }
    }

    GlobalShortcut { appid: "hyprism"; name: "widgets"; description: "Widgets"; onPressed: root.toggle() }
    IpcHandler {
        target: "widgets"
        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function edit(): void { root.show("", true) }
        function close(): void { root.close() }
        function state(): string { return JSON.stringify({ open: root.open, editing: root.editing, items: root.saved }) }
    }
}
