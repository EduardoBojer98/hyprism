pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import "WidgetGrid.js" as Grid

// The widget panel: tiles that slide in at a side of the screen (Super+D, the bar's and the dock's Widgets button, a hot
// corner, `qs ipc call widgets toggle`), or that live on the desktop behind the windows and come to the front the same way. This is the list of widgets and what is on the panel; WidgetPanel.qml draws it.
// To add a widget: a file widgets/<id>.qml (a WidgetBody) and a row in `all`.
Singleton {
    id: root
    // sizes: s one cell, m two side by side, l two by two; the first is the one it is added in
    readonly property var all: ({
        weather:    { name: "Weather", glyph: "\u{F0595}", sizes: ["m", "s", "l"], about: "The sky now and the hours ahead" },
        clock:      { name: "Clock", glyph: "\u{F0954}", sizes: ["s"], about: "A dial with numerals" },
        calendar:   { name: "Calendar", glyph: "\u{F00ED}", sizes: ["s", "l"], about: "Today and what comes next, or the month" },
        media:      { name: "Now playing", glyph: "\u{F075A}", sizes: ["m", "s"], about: "The cover, the track and its controls" },
        todo:       { name: "To-do", glyph: "\u{F0139}", sizes: ["m", "l"], about: "A short list to tick off" },
        notes:      { name: "Notes", glyph: "\u{F09ED}", sizes: ["m", "s", "l"], about: "A sheet of paper for anything" },
        timer:      { name: "Timer", glyph: "\u{F051B}", sizes: ["s", "m"], about: "Counts down and rings, also with the panel closed" },
        system:     { name: "System", glyph: "\u{F035B}", sizes: ["m", "l"], about: "Processor, memory and graphics" },
        battery:    { name: "Batteries", glyph: "\u{F0079}", sizes: ["m", "s"], about: "This computer, Bluetooth devices and your phone" },
        network:    { name: "Network", glyph: "\u{F05A9}", sizes: ["m", "s"], about: "The connection and its speed" },
        storage:    { name: "Storage", glyph: "\u{F02CA}", sizes: ["s", "m"], about: "How full your disks are" },
        agents:     { name: "Coding agents", glyph: "\u{F06A9}", sizes: ["m", "l"], about: "Which session needs you, and your plan" },
        worldclock: { name: "World clock", glyph: "\u{F01E7}", sizes: ["m"], about: "The time in up to four places" },
        clipboard:  { name: "Clipboard", glyph: "\u{F014C}", sizes: ["m", "l"], about: "What you copied last; click to copy it again" },
        files:      { name: "Recent files", glyph: "\u{F01DA}", sizes: ["m", "l"], about: "The newest files in Downloads, or in a folder you choose" }
    })
    readonly property var sizes: { const o = {}; for (const id of Object.keys(all)) o[id] = all[id].sizes; return o }
    readonly property var sizeNames: ({ s: "Small", m: "Medium", l: "Large" })
    readonly property var saved: Grid.clean(Config.widgets.items, sizes)          // "id:size", in order
    readonly property var unused: Object.keys(all).filter(id => !saved.some(k => Grid.idOf(k) === id))
    readonly property var grid: Grid.pack(saved)
    function idOf(key) { return Grid.idOf(key) }
    function sizeOf(id) { const k = saved.find(k => Grid.idOf(k) === id); return k ? Grid.sizeOf(k) : all[id].sizes[0] }
    function save(list) { Config.set("widgets", "items", list) }
    function add(id) { if (unused.includes(id)) save(saved.concat([id + ":" + all[id].sizes[0]])) }
    function remove(id) { save(saved.filter(k => Grid.idOf(k) !== id)) }
    function resize(id, size) { save(saved.map(k => Grid.idOf(k) === id ? id + ":" + size : k)) }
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

    // on the desktop: a panel of its own that stays behind the windows; called on its screen, that one comes to the front
    readonly property bool pinned: Config.widgets.place === "desktop"
    readonly property var home: Quickshell.screens.find(s => Config.widgets.screen !== "" && Displays.matches(Config.widgets.screen, s))
                                ?? Quickshell.screens.find(s => Machine.realScreen(s.name)) ?? Quickshell.screens[0]
    WidgetPanel { raised: root.open && !(root.pinned && root.screen === root.home) }
    LazyLoader { active: root.pinned; WidgetPanel { pinned: true; raised: root.open && root.screen === root.home } }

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
