pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// Your coding agents (Claude Code, also on a local model, and Codex), for the bar's item and its panel: who waits for you,
// who works, who has finished. `agent-sessions watch` (~/.local/bin) reads the files they keep themselves; it runs only
// while a bar shows the item.
//   ClaudeCode.mood ("alert" | "work" | "happy" | "sleep") · ClaudeCode.toggle(item) · ClaudeCode.show(id)
//   ClaudeCode.next(): to the session that has waited longest, or the panel when none waits (`qs ipc call agents next`)
Singleton {
    id: root
    readonly property bool open: IslandState.view === "claude"
    property int readers: 0                 // the bar items showing it
    property var byId: ({})                 // pid as text -> the script's session, plus `mood`
    property var models: []                 // what Ollama holds in memory: { name, gb }
    property bool hook: false               // permission requests can be answered here
    property var limits: []                 // your plan: { name, used, resets }
    property var projects: []               // folders worked in last: { name, path }
    property var fresh: ({})                // finished since the panel was last closed: pid -> true
    readonly property var all: Object.values(byId)
    function count(mood) { return all.filter(s => s.mood === mood).length }
    readonly property int waiting: count("alert")
    readonly property int working: count("work")
    readonly property int finished: count("happy")
    readonly property int idle: count("sleep")
    // somebody has waited over five minutes: Clawd stops being polite (not during Do Not Disturb)
    readonly property bool frantic: !Notifications.dnd && all.some(s => s.mood === "alert" && Sys.now.getTime() / 1000 - s.since > 300)
    onFranticChanged: if (frantic && BarItems.settings("claude").sound === true) Notifications.playSound("window-attention")
    readonly property string mood: waiting ? "alert" : working ? "work" : finished ? "happy" : "sleep"
    // the panel's order, as keys, so a row stays the same row while its text changes
    readonly property var ids: {
        const rank = ["alert", "happy", "work", "sleep"]
        return Object.keys(byId).sort((a, b) => rank.indexOf(byId[a].mood) - rank.indexOf(byId[b].mood) || byId[b].since - byId[a].since || a - b)
    }
    readonly property string summary: {
        const parts = [[waiting, "waiting for you"], [working, "working"], [finished, "finished"], [idle, "idle"]]
        return parts.filter(p => p[0] > 0).map(p => p[0] + " " + p[1]).join(" · ")
    }

    function toggle(from) { IslandState.toggle("claude", from) }
    function show(id) { Quickshell.execDetached(["agent-sessions", "open", id]) }
    function begin(folder) { Quickshell.execDetached(["agent-sessions", "new", folder]) }
    function answer(key, said) { Quickshell.execDetached(["agent-sessions", "answer", key, said]) }   // "allow", "session" or "deny"
    function setHook(on) { Quickshell.execDetached(["agent-sessions", "hook", on ? "on" : "off"]) }
    function next() {
        const first = all.filter(s => s.mood === "alert").sort((a, b) => a.since - b.since)[0]
        if (first) show(first.id); else toggle()
    }
    function readPlan() { plan.running = true }
    function age(since) {
        const m = Math.floor((Sys.now.getTime() / 1000 - since) / 60)
        return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d"
    }

    function take(list) {
        const now = {}, done = {}
        for (const s of list) {
            const id = s.id, was = byId[id]
            if (s.state === "idle" && (fresh[id] || (was && was.state !== "idle"))) done[id] = true
            now[id] = Object.assign({}, s, { mood: s.state === "waiting" ? "alert" : s.state === "busy" ? "work" : done[id] ? "happy" : "sleep" })
        }
        fresh = done
        byId = now
        if (open && list.length === 0 && models.length === 0) IslandState.close()   // Claude Code was closed: its item goes, so does the panel
    }
    onOpenChanged: {
        if (open) { readPlan(); folders.running = true }
        else { fresh = {}; take(all) }   // you have seen what finished
    }

    Process {
        id: reader
        running: root.readers > 0
        command: ["agent-sessions", "watch"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line)
                    root.models = d.models
                    root.hook = d.hook
                    root.take(d.sessions)
                } catch (e) { console.warn("agent-sessions: " + e) }
            }
        }
        onExited: { root.models = []; root.take([]); again.restart() }   // nothing known: hidden, not a stale picture
    }
    Timer { id: again; interval: 10000; onTriggered: reader.running = Qt.binding(() => root.readers > 0) }
    Process {   // your plan's limits; the script keeps them five minutes
        id: plan
        command: ["agent-sessions", "usage"]
        stdout: StdioCollector { onStreamFinished: { try { root.limits = JSON.parse(text) } catch (e) { console.warn("agent-sessions usage: " + e) } } }
    }
    Process {
        id: folders
        command: ["agent-sessions", "projects"]
        stdout: StdioCollector { onStreamFinished: { try { root.projects = JSON.parse(text) } catch (e) { console.warn("agent-sessions projects: " + e) } } }
    }
    GlobalShortcut { appid: "hyprism"; name: "agents-next"; description: "Go to the coding agent that waits for you"; onPressed: root.next() }
    IpcHandler {
        target: "agents"
        function next(): void { root.next() }
        function toggle(): void { root.toggle() }
    }
}
