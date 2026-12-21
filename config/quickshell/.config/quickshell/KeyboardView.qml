import QtQuick
import QtQuick.Layouts

// The language picker, host-agnostic (Keyboard.qml puts it in a popup; a pill or the island can show it the same
// way), built like IslandNotifications: the current layout's code big, the title and the layout's name, a hairline,
// the layouts as rows (the current one marked), and a link to the keyboard settings.
// Up / Down move over the rows, Enter switches to the one under the highlight, Escape closes.
//
//   US   Input sources
//        English (US)
//   ─────────────────────
//   [US] English (US)  ✓
//   [RS] Serbian (Latin)
//                 ⚙ Keyboard settings
Item {
    id: v
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // a layout was picked, or the foot opened Settings

    readonly property Item list: menu   // what the host gives the keyboard to
    readonly property int pad: Theme.spaceS

    implicitWidth: Theme.panelWidth
    implicitHeight: col.implicitHeight + pad * 2

    // the highlight starts on the current layout
    onShownChanged: if (shown) Qt.callLater(() => { if (typeof menu?.move === "function") menu.move(0, Keyboard.active) })   // the copy may be gone by then
    function pick(i) { Keyboard.use(i); v.close() }

    // returns true when the key was used (MenuList moves between the rows itself once a row has the focus)
    function key(event) {
        const rows = menu.rows(), at = rows.findIndex(r => r.activeFocus)
        if (event.key === Qt.Key_Down) { menu.move(1); return true }
        if (event.key === Qt.Key_Up) { menu.move(-1); return true }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && rows.length) { pick(at < 0 ? Keyboard.active : at); return true }
        if (event.key === Qt.Key_Escape) { close(); return true }
        return false
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: v.pad }
        spacing: Theme.spaceS

        PanelPart {
            shown: v.shown; order: 0
            PanelHead {
                width: parent.width
                big: Keyboard.short
                title: "Input sources"
                sub: Keyboard.layouts[Keyboard.active]?.name ?? ""
            }
        }
        PanelPart {
            shown: v.shown; order: 1
            Rectangle { width: parent.width; height: 1; color: Theme.stroke }
        }
        PanelPart {
            shown: v.shown; order: 2
            MenuList {
                id: menu
                width: parent.width
                Repeater {
                    model: Keyboard.layouts
                    MenuRow {
                        id: row
                        required property var modelData
                        required property int index
                        label: modelData.name
                        checked: index === Keyboard.active
                        bold: checked
                        onClicked: v.pick(index)
                        Rectangle {   // the same keycap as in the bar
                            width: Theme.iconSmall + 10; height: Theme.iconSmall
                            radius: Math.min(4, Theme.radiusSmall)
                            color: "transparent"
                            border { color: Qt.alpha(row.ink, 0.45); width: 1 }
                            Text {
                                anchors.centerIn: parent
                                text: row.modelData.code.toUpperCase()
                                color: row.ink
                                font { family: Theme.font; pixelSize: Theme.fontCaption - 2; weight: Font.Bold; letterSpacing: 0.3 }
                            }
                        }
                    }
                }
            }
        }
        PanelPart {
            shown: v.shown; order: 3
            PanelFoot { width: parent.width; page: "input"; label: "Keyboard settings"; onActivated: v.close() }
        }
    }
}
