import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// The screens beside the built-in one: a brightness slider for each that answers over DDC/CI, and how they are used. In the
// Control Center's Brightness list and the bar's brightness flyout.
ColumnLayout {
    id: mod
    property var host: null    // the panel it sits in (PanelState)
    property int answered: 0   // external monitors that answered (each shows a slider)
    // more than one screen, or a saved preset: a row that opens the display switcher (Super+P)
    readonly property bool hasArrange: Hyprland.monitors.values.length > 1 || Displays.presets.length > 0
    readonly property bool hasAny: answered > 0 || hasArrange
    Layout.fillWidth: true
    spacing: Theme.spaceS

    // external monitors over DDC/CI (VCP 0x10); read each time the panel opens, hidden when
    // a monitor doesn't answer (DDC/CI off in its menu)
    Repeater {
        id: externals
        model: mod.host.open ? Hyprland.monitors.values.filter(m => !m.name.startsWith("eDP") && Machine.realScreen(m.name)) : []
        ColumnLayout {
            id: ext
            required property var modelData
            property string bus: ""
            property int max: 100
            property real value: -1
            readonly property bool answered: value >= 0   // not `visible`: that is false while the tile is hidden
            visible: answered
            onAnsweredChanged: mod.answered += answered ? 1 : -1
            Component.onDestruction: if (answered) mod.answered--
            Layout.fillWidth: true
            spacing: 4
            ControlCenterBar {
                label: ext.modelData.lastIpcObject?.model || ext.modelData.name
                icon: "\u{F0379}"
                value: Math.max(0, ext.value)
                onMoved: v => { ext.value = Math.max(0.01, v); ddcSet.restart() }
            }
            Process {
                running: true
                command: ["sh", "-c", "b=$(readlink -f /sys/class/drm/card*-\"$1\"/ddc | sed 's/.*i2c-//'); [ -n \"$b\" ] || exit 1; echo \"$b\"; ddcutil --bus \"$b\" getvcp 10 --terse", "sh", ext.modelData.name]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const l = text.trim().split("\n")   // "6", "VCP 10 C 80 100"
                        const v = (l[1] ?? "").split(" ")
                        if (v[0] !== "VCP" || !(parseInt(v[4]) > 0)) return
                        ext.bus = l[0]; ext.max = parseInt(v[4]); ext.value = parseInt(v[3]) / ext.max
                    }
                }
            }
            Timer {   // DDC is slow: send once dragging pauses
                id: ddcSet
                interval: 150
                onTriggered: Quickshell.execDetached(["ddcutil", "--bus", ext.bus, "--noverify", "setvcp", "10", String(Math.round(ext.value * ext.max))])
            }
        }
    }
    Rectangle {   // "Displays  Extended ›": opens the switcher (extend, mirror, one screen, presets, settings)
        visible: mod.hasArrange
        Layout.fillWidth: true
        implicitHeight: 34
        radius: Theme.radiusSmall
        color: arrangeArea.containsMouse ? Theme.fillHover : "transparent"
        readonly property string how: {
            const a = Displays.arrangement
            return a === "mirror" ? "Mirrored" : a.startsWith("only:") ? "Only " + Displays.label(Displays.monitorOf(a.slice(5)) ?? { name: a.slice(5) }) : "Extended"
        }
        Row {
            anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: Theme.spaceS
            Text { text: "\u{F0379}"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
            Text { text: "Displays"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
        }
        Text {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            text: parent.how + "  \u{F0142}"
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        MouseArea {
            id: arrangeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: "Displays: " + parent.how + ". Choose how the screens are used"
            onClicked: { Flyouts.hideAll(); Displays.switcherOpen = true }
        }
    }
}
