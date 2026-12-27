import Quickshell
import QtQuick
import "WidgetGrid.js" as Grid

// The widgets on their grid of four columns, and how they are arranged: the panel (WidgetPanel.qml) and Settings > Widgets
// both show one. Editing: drag a tile to move it, drag its corner to resize it, the pencil or a click opens its settings, "-" takes it off.
// Keys on a tile: arrows move it, plus and minus change its size, Delete removes it.
Item {
    id: board
    property int unit: Math.round(Config.widgets.cell * Math.max(1, Theme.fontScale))   // one cell
    readonly property int gap: Theme.spaceS + 2
    property bool editing: false
    property bool live: true
    property bool atRight: true
    property real reveal: 1                       // 0 to 1: the tiles slide in one after another
    property string picked: ""                    // the tile whose settings are open, in a popup beside or over the board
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
        if (draft && JSON.stringify(draft) !== JSON.stringify(Widgets.saved)) Widgets.save(draft)
        forget()
    }
    function forget() { draft = null; dragged = ""; sized = ""; held = null }

    // the tile in hand. The pointer is kept in the view's own coordinates, so the tile keeps up while the view scrolls
    property Item held: null
    property Item view: null                      // the Flickable around the board
    property point hand
    property rect frame                           // while a corner is pulled: the outline under the pointer
    function grab(card) {
        let p = board.parent
        while (p && p.contentY === undefined) p = p.parent
        view = p; held = card; draft = Widgets.saved.slice()
    }
    function point(from, x, y) { hand = from.mapToItem(view ?? board, x, y); follow() }
    function follow() { const p = (view ?? board).mapToItem(board, hand.x, hand.y); held.follow(p.x, p.y) }
    Timer {   // near the top or bottom of the view it scrolls, as long as there is more of the board that way
        running: board.held !== null && board.view !== null
        interval: 16; repeat: true
        onTriggered: {
            const v = board.view, edge = Theme.spaceXl * 2, top = board.mapToItem(v, 0, 0).y, end = board.mapToItem(v, 0, board.height).y
            const by = board.hand.y < edge && top < Theme.spaceM ? board.hand.y - edge : board.hand.y > v.height - edge && end > v.height - Theme.spaceM ? board.hand.y - v.height + edge : 0
            const to = Math.max(0, Math.min(v.contentHeight - v.height, v.contentY + Math.max(-14, Math.min(14, by / 4))))
            if (by === 0 || to === v.contentY) return
            v.contentY = to
            board.follow()
        }
    }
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
    Rectangle {   // the outline that follows the pointer; the tile itself takes the nearest size it comes in
        visible: board.sized !== ""
        x: board.frame.x; y: board.frame.y; width: board.frame.width; height: board.frame.height
        z: 3
        radius: Theme.radiusPanel
        color: Theme.accentWash
        border { width: 2.5; color: Theme.accent }
        Rectangle {
            anchors { right: parent.right; bottom: parent.bottom; margins: -Theme.spaceS }
            width: Math.max(32, Theme.hit); height: width; radius: width / 2
            scale: 1 / board.scale
            color: Theme.accent
            Text { anchors.centerIn: parent; text: "\u{F0E75}"; color: Theme.accentText; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
        }
    }
}
