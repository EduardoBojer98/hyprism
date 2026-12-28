import Quickshell
import Quickshell.Widgets
import QtQuick
import "WidgetGrid.js" as Grid

// The Control Center's blocks on their grid, and the list one of them opens, where the layout wants it (ControlCenter.opens):
//   grow    out of its block, until it stands in the grid's place      page  slides in over the grid
//   inline  unfolds under its row, the rows below move down            side  a column beside the grid,
//                                                                       or over the half its block isn't in
// While `host.editing` the blocks are dragged, resized and removed instead (ControlCenterCell.qml). Settings draws the same board.
Item {
    id: board
    property var host: null       // the panel it sits in (PanelState)
    readonly property bool editing: host?.editing ?? false
    readonly property int gap: ControlCenter.gap
    readonly property int rowGap: ControlCenter.layout === "rows" ? Math.round(gap / 2) : gap   // rows read as one list
    readonly property int row: ControlCenter.rowHeight
    readonly property real step: ControlCenter.cell + gap
    readonly property int columns: ControlCenter.columns
    readonly property string opens: ControlCenter.opens

    // the arrangement while a block is dragged or resized; saved when it is let go
    property var draft: null
    property string dragged: ""
    property string sized: ""
    property rect frame             // while a corner is pulled: the outline under the pointer
    property real frameRadius: 0
    readonly property var list: ControlCenter.shown(editing, draft ?? ControlCenter.saved)
    readonly property var packed: Grid.pack(list, columns)
    readonly property real blocksWidth: columns * step - gap
    readonly property real blocksHeight: Math.max(0, packed.rows * (row + rowGap) - rowGap)
    function drop() {
        if (draft) ControlCenter.save(draft)
        forget()
    }
    function forget() { draft = null; dragged = ""; sized = "" }
    onEditingChanged: if (!editing) forget()
    function block(id) {
        for (let i = 0; i < blocks.count; i++) if (blocks.itemAt(i)?.id_ === id) return blocks.itemAt(i)
        return null
    }

    // ---- the open list ----
    readonly property string want: editing ? "" : host?.expanded ?? ""
    property string listName          // stays while the list closes
    property Item returnTo: null      // the block that had the keyboard when it opened
    readonly property string source: list.map(k => Grid.idOf(k)).find(id => ControlCenter.info(id).list === listName) ?? ""
    readonly property var from: packed.cells[source] ?? null   // null: its block isn't on the panel
    readonly property bool beside: opens === "side" && ControlCenter.listBeside
    // Shelf without room for a column: the first covered cell of the four, else -1
    readonly property int covered: opens !== "side" || beside || p === 0 ? -1 : from && from.x >= 4 ? 0 : 4
    readonly property bool covers: opens === "grow" || opens === "page"
    property real p: want !== "" ? 1 : 0
    Behavior on p { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    onWantChanged: {
        if (want === "") { returnTo?.takeFocus(); returnTo = null; return }
        listName = want
        if (p === 1) Qt.callLater(reveal)
        const b = block(source)
        if (b?.hasFocus) { returnTo = b; Qt.callLater(() => content.item?.focusBack()) }
    }
    // a list that opens below the fold is scrolled into sight, one that takes the grid's place starts at its top
    onPChanged: if (p === 1) reveal()
    function reveal() {
        let f = parent
        while (f && f.contentY === undefined) f = f.parent
        if (!f) return
        const top = mapToItem(f.contentItem, 0, 0).y, y = from && opens === "inline" ? top + from.y * (row + rowGap) : 0
        const end = y + row + rowGap + listHeight + ControlCenter.pad
        if (y < f.contentY) f.contentY = y
        else if (opens === "inline" && end > f.contentY + f.height) f.contentY = Math.min(y, end - f.height)
    }
    readonly property real listHeight: content.implicitHeight
    readonly property real pushed: opens === "inline" ? p * (listHeight + rowGap) : 0   // how far the rows below it move

    function mix(a, b) { return a + (b - a) * p }
    implicitWidth: blocksWidth + (beside ? p * (ControlCenter.innerWidth + gap) : 0)
    implicitHeight: covers ? mix(blocksHeight, listHeight) : opens === "side" ? mix(blocksHeight, Math.max(blocksHeight, listHeight)) : blocksHeight + pushed
    clip: opens === "page" && p > 0

    Item {
        id: field
        width: board.blocksWidth; height: board.blocksHeight
        x: board.opens === "page" && Theme.moves ? -board.p * width * 0.3 : 0
        opacity: board.covers ? Math.max(0, 1 - board.p * 1.6) : 1
        visible: opacity > 0
        Repeater {
            id: blocks
            // plain ids, so a block stays the same item when it moves or changes size
            model: ScriptModel { values: board.list.map(k => Grid.idOf(k)) }
            ControlCenterCell { grid: board; host: board.host }
        }
        Rectangle {   // the block itself takes the nearest size it comes in
            visible: board.sized !== ""
            x: board.frame.x; y: board.frame.y; width: board.frame.width; height: board.frame.height
            z: 4
            radius: Math.min(board.frameRadius, width / 2, height / 2)
            color: Theme.accentWash
            border { width: 2; color: Theme.accent }
            Rectangle {
                anchors { right: parent.right; bottom: parent.bottom; margins: -5 }
                width: Theme.hit ? 32 : 24; height: width; radius: width / 2
                color: Theme.accent
                CenteredGlyph { text: "\u{F0E75}"; color: Theme.accentText; size: Theme.glyphS }
            }
        }
    }

    ClippingRectangle {
        readonly property var at: board.from ? { x: board.from.x * board.step, y: board.from.y * (board.row + board.rowGap), w: board.from.w * board.step - board.gap, h: board.from.h * (board.row + board.rowGap) - board.rowGap }
                                            : { x: 0, y: 0, w: board.blocksWidth, h: 0 }
        readonly property bool grows: board.opens === "grow" && Theme.moves
        visible: board.p > 0
        x: grows ? board.mix(at.x, 0) : board.opens === "page" && Theme.moves ? (1 - board.p) * board.blocksWidth : board.opens === "side" ? (board.beside ? board.blocksWidth + board.gap : board.covered * board.step) : 0
        y: grows ? board.mix(at.y, 0) : board.opens === "inline" && board.from ? at.y + at.h + board.rowGap : 0
        width: grows ? board.mix(at.w, board.blocksWidth) : board.opens === "side" ? ControlCenter.innerWidth : board.blocksWidth
        height: grows ? board.mix(at.h, board.listHeight) : board.opens === "inline" ? board.p * board.listHeight : board.opens === "side" ? Math.max(board.listHeight, board.blocksHeight) : board.listHeight
        radius: board.opens === "inline" ? Theme.radiusSmall : Theme.radiusPanel
        color: Theme.fill
        opacity: grows ? Math.min(1, board.p * 2) : board.p
        ControlCenterList {
            id: content
            width: board.opens === "side" ? ControlCenter.innerWidth : board.blocksWidth
            opacity: Math.max(0, board.p * 2 - 1)
            active: board.want !== "" || board.p > 0
            host: board.host
            name: board.listName
            back: board.covers
            bare: board.opens === "inline" && board.from !== null
            plain: true
            onClosed: board.host.toggleExpanded(board.listName)
        }
    }
}
