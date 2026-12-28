pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Your own calendars (Settings > Calendar): `calendar-events` (~/.local/bin) fetches them and works out what repeats.
// Their addresses open them for anyone, so they stay in that script's private file and never come through here again.
Singleton {
    id: root
    property var list: []          // [{ id, name, from }]
    property var days: ({})        // "2026-01-07" -> [{ title, time }], time "" = all day
    property var errors: ({})      // id -> what went wrong; its events are then the ones fetched last
    property string note: ""       // the last add or remove, when it failed
    readonly property bool busy: change.running

    function add(name, address) { note = ""; change.send = address; change.command = ["calendar-events", "add", name]; change.running = true }
    function remove(id) { note = ""; change.send = ""; change.command = ["calendar-events", "remove", id]; change.running = true }
    function refresh() { reader.command = ["calendar-events", "events", "now"]; reader.running = true }
    signal added()

    Component.onCompleted: lister.running = true
    Process {
        id: lister
        command: ["calendar-events", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.list = JSON.parse(text) } catch (e) { root.list = [] }
                if (root.list.length) { reader.command = ["calendar-events", "events"]; reader.running = true } else { root.days = {}; root.errors = {} }
            }
        }
    }
    Process {
        id: reader
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); root.days = d.days; root.errors = d.errors } catch (e) {} } }
    }
    Process {
        id: change
        property string send: ""
        stdinEnabled: true
        onStarted: { write(send + "\n"); send = "" }
        stderr: StdioCollector { id: why }
        onExited: code => {
            root.note = code === 0 ? "" : why.text.trim().split("\n").pop().replace(/^calendar-events: /, "")
            if (code === 0 && command[1] === "add") root.added()
            lister.running = true
        }
    }
    Timer { running: root.list.length > 0; interval: 31 * 60 * 1000; repeat: true; onTriggered: lister.running = true }   // just past the script's half hour
}
