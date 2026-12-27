import QtQuick
import Quickshell
import Quickshell.Widgets
import qs

// Apps: your favourites as large icons (Settings > Widgets), or the dock's pinned ones when you chose none.
WidgetBody {
    id: b
    readonly property var picked: Array.from(Config.widgets.apps.length ? Config.widgets.apps : Config.dock.pinned)
    readonly property int across: cols === 2 ? 2 : rows === 1 ? 5 : 4
    readonly property int fits: across * rows
    readonly property var list: { DesktopEntries.applications.values.length; return picked.filter(id => DesktopEntries.byId(id)).slice(0, fits) }
    WidgetLabel { visible: b.list.length === 0; anchors.centerIn: parent; width: parent.width - b.pad * 2; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; look: "caption"; text: "Choose apps in Settings, Widgets" }
    Grid {
        id: grid
        anchors { fill: parent; margins: Theme.spaceS }
        columns: b.across
        Repeater {
            model: ScriptModel { values: b.list }
            WidgetRow {
                id: app
                required property string modelData
                readonly property var entry: DesktopEntries.byId(modelData)
                width: grid.width / b.across; height: grid.height / b.rows
                radius: Theme.radius
                label: "Open " + (entry?.name ?? modelData)
                onClicked: { Widgets.close(); entry?.execute() }
                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: Theme.spaceXs
                    IconImage {
                        anchors.horizontalCenter: parent.horizontalCenter
                        implicitSize: Math.round(Math.min(app.width, app.height) * 0.56)
                        source: Quickshell.iconPath(app.entry?.icon ?? "", "application-x-executable")
                        scale: app.lit && Theme.moves ? 1.1 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
                    }
                    WidgetLabel { width: parent.width; horizontalAlignment: Text.AlignHCenter; look: "caption"; color: Theme.text; text: app.entry?.name ?? "" }
                }
            }
        }
    }
}
