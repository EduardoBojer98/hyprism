pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "WidgetSums.js" as Sums

// What you write into the widgets, kept in ~/.local/share/hyprism/widgets.json: notes, to-dos, habits, countdowns and the timer
// (which rings with the panel closed, and survives a restart of the shell).
Singleton {
    id: root
    property string notes: ""
    property var todos: []             // { text, done }
    property var habits: []            // { name, days: ["2026-12-27", …] }: the days it was done
    property var countdowns: []        // { name, date: "2026-12-31" }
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
    function addHabit(name) { name = name.trim().slice(0, 60); if (name && !habits.some(h => h.name === name)) habits = habits.concat([{ name: name, days: [] }]) }
    function dropHabit(i) { habits = habits.filter((h, n) => n !== i) }
    function tickHabit(i, day) { habits = habits.map((h, n) => n !== i ? h : { name: h.name, days: h.days.includes(day) ? h.days.filter(d => d !== day) : h.days.concat([day]).sort() }) }
    // false when the date isn't one ("2026-02-31")
    function addCountdown(name, date) {
        const d = Sums.day(date)
        if (!name.trim() || !d) return false
        countdowns = countdowns.concat([{ name: name.trim().slice(0, 60), date: date }]).sort((a, b) => a.date < b.date ? -1 : 1)
        return true
    }
    function dropCountdown(i) { countdowns = countdowns.filter((c, n) => n !== i) }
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
    onHabitsChanged: later()
    onCountdownsChanged: later()
    onLengthChanged: later()
    onEndsAtChanged: later()
    onLeftChanged: later()
    function later() { if (restored) saveLater.restart() }
    Timer { id: saveLater; interval: 400; onTriggered: root.write() }
    function write() { store.setText(JSON.stringify({ notes: notes, todos: todos, habits: habits, countdowns: countdowns, timer: { length: length, endsAt: endsAt, left: left } }, null, 1)) }
    Component.onDestruction: if (saveLater.running) write()
    FileView {
        id: store
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/hyprism/widgets.json"
        onLoaded: {
            try {
                const d = JSON.parse(text())
                root.notes = String(d.notes ?? "")
                root.todos = (Array.isArray(d.todos) ? d.todos : []).filter(t => t && typeof t.text === "string").map(t => ({ text: t.text, done: t.done === true }))
                root.habits = (Array.isArray(d.habits) ? d.habits : []).filter(h => h && typeof h.name === "string").map(h => ({ name: h.name, days: (Array.isArray(h.days) ? h.days : []).filter(x => Sums.day(x)) }))
                root.countdowns = (Array.isArray(d.countdowns) ? d.countdowns : []).filter(c => c && typeof c.name === "string" && Sums.day(c.date)).map(c => ({ name: c.name, date: c.date }))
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
