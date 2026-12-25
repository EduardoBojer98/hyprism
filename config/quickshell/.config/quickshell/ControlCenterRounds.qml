import QtQuick
import QtQuick.Layouts

// Control Center part (cards): the small tiles as round switches, four to a row (three when that fills the last row
// better), the rows after the third behind "N more". The lists they open sit underneath (ControlCenterDrops).
ColumnLayout {
    id: mod
    property var host: null   // the panel it sits in (PanelState)
    property var ids: []      // the shown small tiles, in order
    property bool all: false
    readonly property bool editing: (host?.editor ?? null) !== null
    readonly property int perRow: ids.length < 4 ? Math.max(1, ids.length) : ids.length < 11 && (ids.length % 3 || 3) / 3 > (ids.length % 4 || 4) / 4 ? 3 : 4
    readonly property int most: perRow * 3
    readonly property var visibleIds: all || editing || ids.length <= most ? ids : ids.slice(0, most)
    spacing: ControlCenter.gap

    Item {
        id: field
        Layout.fillWidth: true
        implicitHeight: grid.implicitHeight
        DropSpot { enabled: mod.editing; anchors.fill: parent; key: "cc-tile"; mode: "fill"; radius: Theme.radiusLarge; onPlaced: id => mod.host.editor.placedIn("toggles", id) }
        Grid {
            id: grid
            width: parent.width
            columns: mod.perRow
            rowSpacing: Theme.spaceM
            Repeater {
                model: mod.visibleIds
                Item {
                    id: cell
                    required property string modelData
                    readonly property var it: ControlCenter.items[modelData] ?? ({ glyph: "", label: "", status: "" })   // your action tiles: for a moment at start
                    width: grid.width / grid.columns
                    height: round.implicitHeight
                    ControlCenterRound {
                        id: round
                        width: parent.width
                        enabled: !mod.editing
                        host: mod.host
                        glyph: cell.it.glyph
                        label: cell.it.label
                        tip: cell.it.status && !["On", "Off"].includes(cell.it.status) ? cell.it.label + ": " + cell.it.status : cell.it.hint ?? ""
                        active: ControlCenter.isOn(cell.modelData)
                        expandable: cell.it.list !== undefined
                        isExpanded: expandable && mod.host.expanded === cell.it.list
                        onToggled: ControlCenter.activate(cell.modelData)
                        onExpand: mod.host.toggleExpanded(cell.it.list)
                    }
                    ControlCenterPiece { over: round; host: mod.host; what: cell.modelData; name: cell.it.label; glyph: cell.it.glyph }
                }
            }
        }
    }
    Item {   // folds the rest in and out, in place
        visible: !mod.editing && mod.ids.length > mod.most
        Layout.fillWidth: true
        implicitHeight: Theme.ccWell - Theme.spaceS
        Row {
            anchors.centerIn: parent
            spacing: Theme.spaceXs
            Text {
                text: mod.all ? "Fewer" : (mod.ids.length - mod.most) + " more"
                color: moreArea.containsMouse ? Theme.text : Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.Medium }
            }
            Chevron { anchors.verticalCenter: parent.verticalCenter; open: mod.all; size: 12 }
        }
        MouseArea { id: moreArea; Accessible.role: Accessible.Button; Accessible.name: "Show more buttons"; Accessible.onPressAction: mod.all = !mod.all
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mod.all = !mod.all }
    }

    ControlCenterDrops { host: mod.host; ids: mod.ids }
}
