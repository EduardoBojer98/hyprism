import Quickshell
import QtQuick
import "WidgetGrid.js" as Grid

// The widgets on their grid of four columns, and how they are arranged: the panel (WidgetPanel.qml) and Settings > Widgets
// both show one. Editing: drag a tile to move it, drag its corner to resize it, "-" takes it off.
// Keys on a tile: arrows move it, plus and minus change its size, Delete removes it.
Item {
    id: board
    property int unit: Math.round(Config.widgets.cell * Math.max(1, Theme.fontScale))   // one cell
    readonly property int gap: Theme.spaceS + 2
    property bool editing: false
    property bool live: true
    property bool atRight: true
    property real reveal: 1                       // 0 to 1: the tiles slide in one after another
    property bool picks: false                    // a click only picks a tile: something beside the board shows its options
    property string picked: ""
    signal edit()                                 // a right-click on a tile
    // the list while a tile is dragged or resized; saved when it is let go
    property var draft: null
    property string dragged: ""
    property string sized: ""
    readonly property var list: draft ?? Widgets.saved
    readonly property var grid: Grid.pack(list, Widgets.columns)
    readonly property real column: width
    readonly property int spare: editing ? 1 : 0   // a free row to see where more can go
    width: Widgets.columns * (unit + gap) - gap
    height: Math.max(0, (grid.rows + spare) * (unit + gap) - gap)

    // a tile's own way in: `order` of them later than the first, slowing down as it lands
    function arrived(order) { const late = Math.min(order, 8) * 0.05; return 1 - Math.pow(1 - Math.max(0, Math.min(1, (reveal - late) / 0.6)), 3) }
    function drop() {
        if (draft) Widgets.save(draft)
        forget()
    }
    function forget() { draft = null; dragged = ""; sized = "" }
    onEditingChanged: if (!editing) { forget(); picked = "" }

    Repeater {   // the cells
        model: board.editing ? Widgets.columns * (board.grid.rows + 1) : 0
        Rectangle {
            required property int index
            x: (index % Widgets.columns) * (board.unit + board.gap); y: Math.floor(index / Widgets.columns) * (board.unit + board.gap)
            width: board.unit; height: width; radius: Theme.radiusPanel
            color: Theme.fill
            border { width: 1; color: Theme.stroke }
        }
    }
    Repeater {
        // plain ids, so a tile stays the same tile when it moves or changes size
        model: ScriptModel { values: board.list.map(k => Grid.idOf(k)) }
        WidgetCard { panel: board }
    }
}
