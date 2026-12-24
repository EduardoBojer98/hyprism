import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Apps with what they use now: icon, name, processor share, memory (Sensors.apps, all processes of an app together).
ColumnLayout {
    id: list
    property var apps: []
    property int rows: 3
    Layout.fillWidth: true
    spacing: Theme.spaceXs
    Repeater {
        model: list.rows          // always as many rows, so the dropdown keeps its size while the list fills and changes
        RowLayout {
            id: row
            required property int index
            readonly property var app: list.apps[index] ?? null
            readonly property var entry: app ? Sensors.entryOf(app.name) : null
            Layout.fillWidth: true
            spacing: Theme.spaceS
            IconImage { implicitSize: Theme.fontSize + 5; opacity: row.app ? 1 : 0; source: Quickshell.iconPath(row.entry?.icon ?? "", "application-x-executable") }
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: row.entry?.name ?? row.app?.name ?? " "; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
            Text { text: !row.app ? "" : row.app.cpu < 0.1 ? "0%" : row.app.cpu.toFixed(row.app.cpu < 10 ? 1 : 0) + "%"; color: (row.app?.cpu ?? 0) >= 50 ? Theme.warning : Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
            Text { Layout.preferredWidth: 58; horizontalAlignment: Text.AlignRight; text: !row.app || !row.app.mem ? "" : row.app.mem >= 1000 ? Sensors.gb(row.app.mem) + " GB" : row.app.mem + " MB"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
        }
    }
}
