import QtQuick
import QtQuick.Layouts

// The language picker, host-agnostic (Keyboard.qml puts it in a popup; a pill or the island can show it the same
// way): the layout you point at is the headline, its real letters are drawn on the keys (the ones that differ from
// the layout in use in the accent), and the layouts follow as rows. The foot has the shortcut that switches and a
// link to the keyboard settings.
// Up / Down move over the rows, Enter switches to the one under the highlight, Escape closes.
//
//   RS   Serbian (Latin)
//        9 keys change
//   [Q][W][E][R][T][Z][U][I][O][P][Š][Đ]
//    [A][S][D][F][G][H][J][K][L][Č][Ć][Ž]
//      [Y][X][C][V][B][N][M][,][.][-]
//   [US] English (US)  ✓
//   [RS] Serbian (Latin)
//   Alt+Shift switches   ⚙ Keyboard settings
Item {
    id: v
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // a layout was picked, or the foot opened Settings

    readonly property Item list: menu   // what the host gives the keyboard to
    readonly property int pad: Theme.spaceS

    implicitWidth: Theme.panelWidth
    implicitHeight: col.implicitHeight + pad * 2

    property int at: Keyboard.active                       // the layout pointed at: the headline and the keys show it
    readonly property bool inUse: at === Keyboard.active
    readonly property var keys: Keyboard.keys[at]?.slice(0, 3) ?? null   // the letter rows
    readonly property var usedKeys: Keyboard.keys[Keyboard.active]?.slice(0, 3) ?? null
    function moved(r, k) { return !!keys && !!usedKeys && keys[r][k] !== usedKeys[r][k] }
    readonly property int changes: keys ? keys.reduce((n, row, r) => n + row.filter((_, k) => moved(r, k)).length, 0) : 0
    readonly property string shortcut: ["Alt+Shift", "Ctrl+Shift", "Caps Lock"][Config.input.shortcut] ?? ""   // as in Settings > Keyboard

    onShownChanged: if (shown) at = Qt.binding(() => Keyboard.active)   // pointing at a row breaks the binding
    function pick(i) { Keyboard.use(i); v.close() }

    // returns true when the key was used (MenuList moves between the rows itself once a row has the focus)
    function key(event) {
        const rows = menu.rows(), at = rows.findIndex(r => r.activeFocus)
        const step = event.key === Qt.Key_Down ? 1 : event.key === Qt.Key_Up ? -1 : 0
        if (step && rows.length) { menu.move(step, at < 0 ? (Keyboard.active + step + rows.length) % rows.length : undefined); return true }   // the first press goes on from the layout in use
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
                big: (Keyboard.layouts[v.at]?.code ?? "us").toUpperCase()
                title: Keyboard.layouts[v.at]?.name ?? ""
                sub: v.inUse ? "In use" : !v.keys || !v.usedKeys ? "" : v.changes === 0 ? "Same letters" : v.changes === 1 ? "1 key changes" : v.changes + " keys change"
            }
        }
        PanelPart {
            shown: v.shown; order: 1
            visible: v.keys !== null   // not by its height: a part once hidden for having none would never come back
            Item {   // the three letter rows, each set in like on a real keyboard
                id: board
                readonly property int gap: 3
                readonly property real unit: (width + gap) / 12.25   // twelve keys and the second row's quarter-key step
                width: parent.width
                height: v.keys ? unit * 3 - gap : 0
                Accessible.role: Accessible.Graphic
                Accessible.name: "Letters on " + (Keyboard.layouts[v.at]?.name ?? "")
                Repeater {
                    model: v.keys ? [12, 12, 10] : []
                    Item {
                        id: line
                        required property int modelData
                        required property int index
                        x: board.unit * [0, 0.25, 0.75][index]; y: board.unit * index
                        Repeater {
                            model: line.modelData
                            Rectangle {
                                id: key
                                required property int index
                                readonly property bool moved: v.moved(line.index, index)
                                x: board.unit * index
                                width: board.unit - board.gap; height: width
                                radius: Math.min(6, Theme.radiusSmall)
                                color: moved ? Theme.accentWash : Theme.fill
                                border { width: moved ? 1 : 0; color: Theme.accent }
                                Behavior on color { enabled: Theme.animate; ColorAnimation { duration: Theme.animFast } }
                                Text {
                                    anchors.centerIn: parent
                                    text: v.keys?.[line.index][key.index] ?? ""
                                    color: key.moved ? Theme.text : Theme.subtext
                                    font { family: Theme.font; pixelSize: Theme.fontCaption; weight: key.moved ? Font.Bold : Font.Medium }
                                }
                            }
                        }
                    }
                }
            }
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
                        implicitHeight: Theme.rowHeight
                        onLitChanged: if (lit) v.at = index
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
            PanelFoot {
                width: parent.width; page: "input"; label: "Keyboard settings"; onActivated: v.close()
                Text {
                    visible: v.shortcut !== ""
                    anchors { left: parent.left; leftMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    text: v.shortcut + " switches"
                    color: Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
            }
        }
    }
}
