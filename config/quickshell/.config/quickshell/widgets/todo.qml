import QtQuick
import QtQuick.Controls
import qs

// To-do: type and press Enter to add, click to tick off, with a ring of how much is done. Kept in WidgetData.
WidgetBody {
    id: b
    readonly property int open: WidgetData.todos.filter(t => !t.done).length
    readonly property int done: WidgetData.todos.length - open
    Item {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad; topMargin: b.pad - 4 }
        height: Theme.controlHeight + Theme.spaceXs
        WidgetRing {
            id: ring
            anchors.verticalCenter: parent.verticalCenter
            width: parent.height; thick: 4
            value: WidgetData.todos.length ? b.done / WidgetData.todos.length * b.wake : 0
            tone: b.tone
            Text { visible: WidgetData.todos.length > 0 && b.open === 0; anchors.centerIn: parent; text: "\u{F012C}"; color: b.tone; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
        }
        WidgetLabel { anchors { left: ring.right; leftMargin: Theme.spaceS; right: clearing.visible ? clearing.left : parent.right; verticalCenter: parent.verticalCenter } look: "title"; text: WidgetData.todos.length === 0 ? "To-do" : b.open === 0 ? "All done" : b.open + " to do" }
        WidgetRow {
            id: clearing
            visible: b.done > 0 && b.wide
            anchors { right: parent.right; rightMargin: -Theme.spaceS; verticalCenter: parent.verticalCenter }
            width: clear.implicitWidth + Theme.spaceS * 2; height: Theme.controlHeight
            label: "Remove the finished ones"
            onClicked: WidgetData.clearDone()
            WidgetLabel { id: clear; anchors.centerIn: parent; look: "caption"; text: "Clear " + b.done + " done" }
        }
    }
    WidgetLabel { visible: WidgetData.todos.length === 0 && b.rows > 1; anchors { left: head.left; right: head.right; top: head.bottom; topMargin: Theme.spaceXs } look: "caption"; text: "Nothing on the list." }
    ListView {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: entry.top; leftMargin: Theme.spaceXs; rightMargin: Theme.spaceXs; bottomMargin: Theme.spaceXs }
        topMargin: ring; bottomMargin: ring
        readonly property int ring: 4   // room for the focus ring, which the list would cut
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: GlassScrollBar {}
        model: WidgetData.todos
        delegate: WidgetRow {
            id: row
            required property var modelData
            required property int index
            x: list.ring; width: list.width - list.ring * 2; height: Math.max(Theme.controlHeight - 2, Theme.hit)
            label: (modelData.done ? "Done: " : "To do: ") + modelData.text
            onClicked: WidgetData.tick(index)
            Keys.onDeletePressed: WidgetData.dropTodo(index)
            Text { id: box; anchors { left: parent.left; leftMargin: Theme.spaceS - 2; verticalCenter: parent.verticalCenter } text: row.modelData.done ? "\u{F05E0}" : "\u{F0130}"; color: row.modelData.done ? b.tone : Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.glyphL - 2 } }
            WidgetLabel { anchors { left: box.right; leftMargin: Theme.spaceS; right: parent.right; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } text: row.modelData.text; color: row.modelData.done ? Theme.muted : Theme.text; font.strikeout: row.modelData.done }
        }
    }
    TextField {
        id: entry
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceS }
        placeholder: b.wide ? "Add something to do" : "Add"
        onAccepted: { WidgetData.addTodo(text); text = ""; list.positionViewAtEnd() }
    }
}
