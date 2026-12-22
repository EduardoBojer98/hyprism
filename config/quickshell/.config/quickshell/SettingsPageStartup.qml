import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// Startup Apps: what really starts at login, straight from ~/.config/autostart (the XDG autostart
// folder that apps' own "start at login" options and KDE Plasma use too). ~/.local/bin/startup-apps
// reads and edits it and starts the entries from Hyprland's autostart.
ColumnLayout {
    id: page
    spacing: 20

    property var entries: []
    property string query: ""
    readonly property var matches: {
        const q = query.trim().toLowerCase()
        if (!q) return []
        const have = entries.map(e => e.id)
        return DesktopEntries.applications.values
            .filter(e => !e.noDisplay && !have.includes(e.id) && (e.name.toLowerCase().includes(q) || e.id.toLowerCase().includes(q)))
            .sort((a, b) => a.name.localeCompare(b.name))
            .slice(0, 8)
    }

    // apps with a window now that don't start by themselves yet
    readonly property var suggested: {
        const have = entries.map(e => e.id), out = []
        for (const t of Hyprland.toplevels.values) {
            const e = DesktopEntries.heuristicLookup(t.wayland?.appId ?? "")
            if (e && !e.noDisplay && !have.includes(e.id) && !out.includes(e)) out.push(e)
        }
        return out.sort((a, b) => a.name.localeCompare(b.name)).slice(0, 4)
    }

    function refresh() { lister.running = true }
    // actions wait their turn: a running Process can't take a second command
    property var queue: []
    function next() {
        if (editor.running) return
        if (!queue.length) { refresh(); return }
        editor.command = ["startup-apps"].concat(queue[0])
        queue = queue.slice(1)
        editor.running = true
    }
    function run(args) { queue = queue.concat([args]); next() }
    function add(id) { run(["add", id]); query = ""; search.text = "" }

    Process {
        id: lister
        running: true
        command: ["startup-apps", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.entries = JSON.parse(text) } catch (e) { page.entries = [] }
                // the old list in settings.json was copied into the folder by startup-apps
                if (Config.startup.apps.length) Config.set("startup", "apps", [])
            }
        }
    }
    Process { id: editor; onExited: page.next() }
    // Running state changes on its own; look again every few seconds while the page is open
    Timer { interval: 4000; repeat: true; running: page.visible; onTriggered: page.refresh() }

    SettingGroup {
        title: "Open at login"
        Text {
            visible: page.entries.length === 0
            Layout.fillWidth: true
            Layout.margins: 16
            text: "Nothing starts at login yet. Search below to add an app."
            color: Theme.muted
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        Repeater {
            model: page.entries
            SettingRow {
                required property var modelData
                label: modelData.name || modelData.id
                hint: !modelData.here ? "Only starts in " + modelData.only.replace(/;$/, "").replace(/;/g, ", ")
                    : modelData.running === true ? "Running now"
                    : modelData.running === false ? (modelData.on ? "Not running" : "Off")
                    : (modelData.on ? "On" : "Off")
                Dropdown {
                    visible: modelData.on && modelData.here
                    width: 130
                    accessibleName: "When " + (modelData.name || modelData.id) + " starts"
                    readonly property var waits: [[0, "At once"], [5, "After 5 s"], [15, "After 15 s"], [30, "After 30 s"], [60, "After 1 min"]]
                    options: waits.map(w => w[1])
                    current: waits.find(w => w[0] === modelData.delay)?.[1] ?? "After " + modelData.delay + " s"
                    onPicked: v => page.run(["delay", modelData.file, String(waits.find(w => w[1] === v)[0])])
                }
                Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: modelData.on
                    onToggled: c => page.run([c ? "on" : "off", modelData.file])
                }
                PillButton { text: "Remove"; onClicked: page.run(["remove", modelData.file]) }
            }
        }
    }

    SettingGroup {
        title: "Add an app"
        Repeater {   // what is open now is what people usually want back
            model: page.query.trim() === "" ? page.suggested : []
            AppRow {
                required property var modelData
                entry: modelData
                action: "Add"
                onTriggered: page.add(modelData.id)
            }
        }
        SettingRow {
            label: "Search"
            hint: page.suggested.length ? "Above: the apps open now" : "Type part of the app's name"
            TextField {
                id: search
                width: 220
                placeholder: "e.g. Discord"
                onTextChanged: page.query = text
                onAccepted: if (page.matches.length) page.add(page.matches[0].id)
            }
        }
        Repeater {
            model: page.matches
            AppRow {
                required property var modelData
                entry: modelData
                action: "Add"
                onTriggered: page.add(modelData.id)
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "Turning an app off keeps it in the list. "
            + "The desktop's own parts (bar, wallpaper, lock, clipboard) always start and aren't listed."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }
}
