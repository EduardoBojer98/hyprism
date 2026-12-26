import QtQuick
import QtQuick.Controls
import qs

// To-do: type and press Enter to add, click to tick off. Kept in WidgetData.
WidgetBody {
    id: b
    readonly property int open: WidgetData.todos.filter(t => !t.done).length
    Item {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad; topMargin: Theme.spaceS }
        height: Theme.controlHeight
        WidgetLabel { anchors.verticalCenter: parent.verticalCenter; look: "title"; text: "To-do" }
        WidgetRow {
            visible: WidgetData.todos.length > b.open
            anchors { right: parent.right; rightMargin: -Theme.spaceS; verticalCenter: parent.verticalCenter }
            width: clear.implicitWidth + Theme.spaceS * 2; height: parent.height
            label: "Remove the finished ones"
            onClicked: WidgetData.clearDone()
            WidgetLabel { id: clear; anchors.centerIn: parent; look: "caption"; text: "Clear " + (WidgetData.todos.length - b.open) + " done" }
        }
        WidgetLabel { visible: WidgetData.todos.length > 0 && WidgetData.todos.length === b.open; anchors { right: parent.right; verticalCenter: parent.verticalCenter } look: "caption"; text: b.open + " to do" }
    }
    WidgetLabel { visible: WidgetData.todos.length === 0; anchors { left: head.left; right: head.right; top: head.bottom } look: "caption"; text: "Nothing on the list." }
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
            Text { id: box; anchors { left: parent.left; leftMargin: Theme.spaceS - 2; verticalCenter: parent.verticalCenter } text: row.modelData.done ? "\u{F05E0}" : "\u{F0130}"; color: row.modelData.done ? Theme.accent : Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.glyphL - 2 } }
            WidgetLabel { anchors { left: box.right; leftMargin: Theme.spaceS; right: parent.right; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } text: row.modelData.text; color: row.modelData.done ? Theme.muted : Theme.text; font.strikeout: row.modelData.done }
        }
    }
    TextField {
        id: entry
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceS }
        placeholder: "Add something to do"
        onAccepted: { WidgetData.addTodo(text); text = ""; list.positionViewAtEnd() }
    }
}
