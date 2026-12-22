import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell

// The Control Center's foot: the user's shortcuts as round buttons (Config.controlCenter.shortcuts, edited in
// Settings > Control Center), and a pencil at the end that opens that editor. `activated` fires first so the panel closes.
Item {
    id: foot
    property var host: null
    signal activated()

    Layout.fillWidth: true
    implicitHeight: Theme.controlHeight

    component Btn: IslandButton {
        id: btn
        property string tip
        size: Theme.ccWell - Theme.spaceXs
        glyphSize: Theme.glyph
        label: tip
        HoverHandler { onHoveredChanged: hovered ? foot.host?.hint(btn, btn.tip) : foot.host?.unhint(btn) }
    }

    RowLayout {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
            model: CcShortcuts.list.slice(0, CcShortcuts.max)
            Btn {
                id: sc
                required property var modelData
                readonly property var d: CcShortcuts.describe(modelData)
                tip: d.label
                glyph: d.icon !== "" ? "" : d.glyph
                opacity: d.ok ? 1 : 0.4
                onClicked: { foot.activated(); CcShortcuts.run(modelData) }
                IconImage {   // an app shows its own icon
                    visible: sc.d.icon !== ""
                    anchors.centerIn: parent
                    implicitSize: Theme.glyph
                    source: Quickshell.iconPath(sc.d.icon, "application-x-executable")
                }
            }
        }
        Item { Layout.fillWidth: true; implicitHeight: 1 }
        Btn { tip: "Edit shortcuts"; glyph: "\u{F03EB}"; onClicked: { foot.activated(); SettingsApp.show("controlcenter") } }
    }
}
