pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// What you write into the widgets, kept in ~/.local/share/hyprism/widgets.json: your notes, your to-do list and the timer
// (which rings with the panel closed, and survives a restart of the shell).
Singleton {
    id: root
    property string notes: ""
    property var todos: []             // { text, done }
    property int length: 25            // the timer's length, minutes
    property double endsAt: 0          // ms since epoch while it runs, else 0
    property double left: 0            // ms left while it is paused, else 0
    readonly property bool running: endsAt > 0
    property double now: Date.now()
    readonly property double remaining: running ? Math.max(0, endsAt - now) : left > 0 ? left : length * 60000
    readonly property string clock: { const s = Math.ceil(remaining / 1000), h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60; return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0") }

    function addTodo(text) { text = text.trim(); if (text) todos = todos.concat([{ text: text, done: false }]) }
    function tick(i) { todos = todos.map((t, n) => n === i ? { text: t.text, done: !t.done } : t) }
    function dropTodo(i) { todos = todos.filter((t, n) => n !== i) }
    function clearDone() { todos = todos.filter(t => !t.done) }
    function start() { now = Date.now(); endsAt = now + remaining; left = 0 }
    function pause() { now = Date.now(); left = Math.max(1, endsAt - now); endsAt = 0 }
    function stop() { endsAt = 0; left = 0 }
    function setLength(minutes) { stop(); length = Math.max(1, Math.min(600, minutes)) }

    Timer {   // by the clock on the wall, so a sleep in between counts too
        running: root.running
        interval: 1000; repeat: true; triggeredOnStart: true
        onTriggered: {
            root.now = Date.now()
            if (root.now < root.endsAt) return
            root.stop()
            if (Config.widgets.ring) Notifications.playSound("alarm-clock-elapsed")
            Quickshell.execDetached(["notify-send", "-a", "Timer", "-u", "critical", "Time is up", root.length === 1 ? "1 minute" : root.length + " minutes"])
        }
    }

    // nothing is written before the saved file is read, so it is never emptied
    property bool restored: false
    onNotesChanged: later()
    onTodosChanged: later()
    onLengthChanged: later()
    onEndsAtChanged: later()
    onLeftChanged: later()
    function later() { if (restored) saveLater.restart() }
    Timer { id: saveLater; interval: 400; onTriggered: root.write() }
    function write() { store.setText(JSON.stringify({ notes: notes, todos: todos, timer: { length: length, endsAt: endsAt, left: left } }, null, 1)) }
    Component.onDestruction: if (saveLater.running) write()
    FileView {
        id: store
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/hyprism/widgets.json"
        onLoaded: {
            try {
                const d = JSON.parse(text())
                root.notes = String(d.notes ?? "")
                root.todos = (Array.isArray(d.todos) ? d.todos : []).filter(t => t && typeof t.text === "string").map(t => ({ text: t.text, done: t.done === true }))
                root.length = Number(d.timer?.length) || 25
                root.endsAt = Number(d.timer?.endsAt) || 0
                root.left = Number(d.timer?.left) || 0
            } catch (e) {   // damaged: kept beside the new one, not overwritten
                console.warn("widgets.json: " + e)
                Quickshell.execDetached(["cp", "--backup=numbered", path, path + ".damaged"])
            }
            root.restored = true
        }
        onLoadFailed: root.restored = true
    }
}
