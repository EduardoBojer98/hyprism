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
        anchors.fill: parent
        spacing: 2
        Repeater {
            model: CcShortcuts.list.slice(0, CcShortcuts.max)
            Btn {
                id: sc
                required property var modelData
                required property int index
                readonly property var d: CcShortcuts.describe(modelData)
                tip: d.label
                glyph: d.icon !== "" ? "" : d.glyph
                opacity: d.ok ? 1 : 0.4
                onClicked: { if (foot.host?.editor) return; foot.activated(); CcShortcuts.run(modelData) }
                Item { id: whole; anchors.fill: parent }
                ControlCenterPiece {   // Settings edits it in place
                    over: whole
                    host: foot.host; kind: "cc-shortcut"; what: sc.index; radius: sc.width / 2
                    name: sc.d.label; glyph: sc.d.glyph
                }
                IconImage {   // an app shows its own icon
                    visible: sc.d.icon !== ""
                    anchors.centerIn: parent
                    implicitSize: Theme.glyph
                    source: Quickshell.iconPath(sc.d.icon, "application-x-executable")
                }
            }
        }
        Item { Layout.fillWidth: true; implicitHeight: 1 }
        Btn {
            readonly property var editor: foot.host?.editor ?? null
            visible: editor === null || CcShortcuts.list.length < CcShortcuts.max
            tip: editor ? "Add a shortcut" : "Edit shortcuts"
            glyph: editor ? "\u{F0415}" : "\u{F03EB}"
            onClicked: { if (editor) return editor.openShortcut(-1); foot.activated(); SettingsApp.show("controlcenter") }
        }
    }
}
