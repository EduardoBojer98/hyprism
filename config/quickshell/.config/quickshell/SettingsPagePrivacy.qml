import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

// Privacy: which apps use the microphone, the camera or the screen now, the lists this computer keeps about what you did
// (with a way to clear each), and what the desktop itself asks the internet for.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    // ---- in use now
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.isStream) }
    function app(n) { return n.properties["application.name"] || n.properties["node.description"] || n.name || "An app" }
    readonly property var listeners: [...new Set(Pipewire.nodes.values.filter(n => n.isStream && n.audio && !n.isSink && n.properties["stream.monitor"] !== "true"
        && n.properties["stream.capture.sink"] !== "true").map(app))]
    property var cameras: []       // programs with a camera open
    property bool hasCamera: false
    Process {
        id: cameraLook
        // find reads the links of your own programs only; PipeWire itself holds the camera for apps that go through it
        command: ["sh", "-c", 'ls /dev/video* >/dev/null 2>&1 && echo "has"; find /proc/[0-9]*/fd -lname "/dev/video*" 2>/dev/null | cut -d/ -f3 | sort -u | while read -r p; do cat "/proc/$p/comm"; done | sort -u']
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n").filter(x => x)
                page.hasCamera = l[0] === "has"
                page.cameras = l.slice(page.hasCamera ? 1 : 0).filter(c => c !== "wireplumber").map(c => c === "pipewire" ? "An app" : DesktopEntries.heuristicLookup(c)?.name ?? c)
            }
        }
    }
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: SettingsApp.open; onTriggered: cameraLook.running = true }

    component InUse: SettingRow {
        id: use
        property var apps: []
        property string none
        hint: apps.length ? "In use by " + apps.join(", ") : none
        Rectangle { visible: use.apps.length > 0; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: Theme.warning }
    }
    SettingGroup {
        title: "In use now"
        InUse {
            label: "Microphone"
            apps: page.listeners
            none: "No app is listening"
            Toggle {
                visible: Sys.source?.audio != null
                anchors.verticalCenter: parent.verticalCenter
                accessibleName: "Microphone on"
                checked: !(Sys.source?.audio?.muted ?? true)
                onToggled: on => { if (Sys.source?.audio) Sys.source.audio.muted = !on }
            }
        }
        InUse { visible: page.hasCamera; label: "Camera"; apps: page.cameras; none: "No app is looking" }
        InUse { label: "Screen"; apps: (Notifications.sharing ? ["an app that shares it"] : []).concat(Sys.recording ? ["the screen recorder"] : []); none: "Nothing records or shares it" }
    }

    // ---- what is kept
    property var kept: ({})        // name -> how many
    Process {
        id: count
        command: ["sh", "-c", 'd="${XDG_DATA_HOME:-$HOME/.local/share}"; echo "recent $(grep -c "<bookmark " "$d/recently-used.xbel" 2>/dev/null)"; '
            + 'echo "clip $(find "$d/clipboard" -mindepth 1 -maxdepth 1 -type d ! -name ".*" ! -exec test -e "{}/pinned" \\; -print 2>/dev/null | wc -l)"; '
            + 'echo "thumbs $(find "${XDG_CACHE_HOME:-$HOME/.cache}/thumbnails" -type f 2>/dev/null | wc -l)"']
        stdout: StdioCollector { onStreamFinished: { const o = {}; for (const l of text.trim().split("\n")) { const p = l.split(" "); o[p[0]] = Number(p[1]) || 0 } page.kept = o } }
    }
    Timer { id: recount; interval: 600; running: true; onTriggered: count.running = true }
    Connections { target: SettingsApp; function onOpenChanged() { if (SettingsApp.open) count.running = true } }
    function wipe(script) { Quickshell.execDetached(["sh", "-c", script]); recount.restart() }
    component Kept: SettingRow {
        id: row
        property int amount
        property string one
        property string many: one + "s"
        signal cleared()
        hint: amount === 0 ? "Empty" : amount + " " + (amount === 1 ? one : many)
        ConfirmButton { enabled: row.amount > 0; Accessible.name: text + " " + row.label; onConfirmed: row.cleared() }
    }
    SettingGroup {
        title: "Kept on this computer"
        Kept {
            label: "Recent files"; one: "file"; amount: page.kept.recent ?? 0
            onCleared: page.wipe('f="${XDG_DATA_HOME:-$HOME/.local/share}/recently-used.xbel"; printf "%s\\n" "<?xml version=\\"1.0\\" encoding=\\"UTF-8\\"?>" "<xbel version=\\"1.0\\"></xbel>" >"$f"')
        }
        Kept { label: "Clipboard history"; one: "copy"; many: "copies"; amount: page.kept.clip ?? 0; onCleared: { Clipboard.run(["clear"]); recount.restart() } }
        Kept { label: "Notifications"; one: "notification"; amount: Notifications.history.length; onCleared: { Notifications.clearAll(); Notifications.clearEarlier() } }
        Kept {
            label: "What you open from Search"; one: "app or action"; many: "apps and actions"; amount: Object.keys(Config.launcher.usage ?? {}).length
            onCleared: Config.set("launcher", "usage", {})
        }
        Kept { label: "Small previews of your pictures"; one: "preview"; amount: page.kept.thumbs ?? 0; onCleared: page.wipe('rm -rf -- "${XDG_CACHE_HOME:-$HOME/.cache}/thumbnails"') }
        SettingRow { label: "Clipboard rules"; hint: "Clear on lock, and apps whose copies are never kept"; PillButton { text: "Clipboard"; onClicked: SettingsApp.show("clipboard") } }
    }

    SettingGroup {
        title: "What the desktop asks the internet for"
        SettingRow { label: "Weather"; hint: Weather.hasPlace ? "Sends the coordinates of your places to open-meteo.com. No account" : "Nothing: no place is set"; PillButton { text: "Weather"; onClicked: SettingsApp.show("weather") } }
        SettingRow { label: "Holidays"; hint: Config.calendar.holidays ? "Asks date.nager.at for your country's days, once a year" : "Off"; PillButton { text: "Calendar"; onClicked: SettingsApp.show("calendar") } }
        SettingRow { label: "Updates"; hint: "Asks GitHub and your package servers what is new"; PillButton { text: "Updates"; onClicked: SettingsApp.show("updates") } }
    }
}
