pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// On-screen keyboard (squeekboard). In tablet mode it pops up while a text field has the focus, and the bar gets a
// button for it (Island.qml); Settings > Touch & Tablet can make it do so always. The Control Center shows it too.
// Shared by the bars on both screens.
Singleton {
    id: root
    property bool visible: false
    property bool installed: false   // squeekboard on the PATH: the tile is offered only then

    // it pops up by itself now: folded, only without an external keyboard. Shown by hand it always comes
    readonly property bool auto: installed && (Config.touch.oskAuto || (Config.touch.oskAutoTablet && Inputs.tablet && !Keyboard.external))
    property string screenName: ""   // the screen it is on, and its upper edge there
    property int top: 0
    // how much of a screen's lower side it takes: a full-screen panel ends above it, or its keys couldn't be tapped
    function inset(screen) { return visible && screen?.name === screenName ? Math.max(0, screen.y + screen.height - top) : 0 }

    // flips at once (two quick taps send show, then hide), then what is on the screen wins
    function toggle() {
        visible = !visible
        Quickshell.execDetached(["busctl", "--user", "call", "sm.puri.OSK0", "/sm/puri/OSK0", "sm.puri.OSK0", "SetVisible", "b", String(visible)])
        readLater.restart()
    }
    Timer { id: readLater; interval: 400; onTriggered: read.running = true }   // a failed call puts the tile back
    Process {   // its layer: there or not, and where
        id: read
        running: true
        command: ["hyprctl", "-j", "layers"]
        stdout: StdioCollector {
            onStreamFinished: {
                let on = "", at = null
                for (const [name, m] of Object.entries(JSON.parse(text || "{}")))
                    for (const level of Object.values(m.levels)) for (const l of level) if (l.namespace === "osk") { on = name; at = l }
                if (at) { root.screenName = on; root.top = at.y }
                root.visible = at !== null
            }
        }
    }
    Connections {   // it came or went by itself
        target: Hyprland
        function onRawEvent(e) {
            if (e.data !== "osk") return
            if (e.name === "openlayer") read.running = true
            else if (e.name === "closelayer") root.visible = false
        }
    }
    readonly property string shape: Quickshell.screens.map(s => `${s.name} ${s.width}x${s.height}`).join()
    onShapeChanged: readLater.restart()   // turned: another height
    Process {
        running: true
        command: ["sh", "-c", "command -v squeekboard"]
        onExited: code => root.installed = code === 0
    }

    // Settings > Touch & Tablet, told to squeekboard through the GNOME settings it reads: pop up on a focused text
    // field, and your keyboard layouts as its languages ("rs" with variant "latin" -> ('xkb', 'rs+latin'))
    readonly property string sources: "[" + Array.from(Config.input.layouts).map(l => `('xkb', '${l.code}${l.variant ? "+" + l.variant : ""}')`).join(", ") + "]"
    readonly property var apply: ["sh", "-c", 'gsettings set org.gnome.desktop.a11y.applications screen-keyboard-enabled "$1"; [ "$2" = true ] && gsettings set org.gnome.desktop.input-sources sources "$3"; true',
                                  "sh", String(auto), String(Config.touch.oskLayouts), sources]
    onApplyChanged: if (installed) Quickshell.execDetached(apply)
    onInstalledChanged: if (installed) Quickshell.execDetached(apply)
}
