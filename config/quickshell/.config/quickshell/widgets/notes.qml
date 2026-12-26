import QtQuick
import QtQuick.Controls
import qs

// Notes: one sheet of paper; what you type is kept (WidgetData).
WidgetBody {
    id: b
    ground: Theme.text
    Rectangle { id: strip; width: parent.width; height: Theme.spaceS; color: Theme.accent }   // the glued edge of the pad
    Flickable {
        id: flick
        anchors { fill: parent; margins: b.pad; topMargin: strip.height + Theme.spaceS; bottomMargin: Theme.spaceS }
        contentHeight: Math.max(height, edit.implicitHeight)
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ScrollBar.vertical: GlassScrollBar {}
        TextEdit {
            id: edit
            width: flick.width; height: flick.contentHeight
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            color: Theme.base
            selectByMouse: true
            selectionColor: Theme.accent; selectedTextColor: Theme.accentText
            font { family: Theme.font; pixelSize: Theme.fontSize }
            activeFocusOnTab: true
            Keys.onTabPressed: nextItemInFocusChain(true).forceActiveFocus()   // on to the next widget, not a tab in the text
            Keys.onBacktabPressed: nextItemInFocusChain(false).forceActiveFocus()
            Accessible.role: Accessible.EditableText
            Accessible.name: "Notes"
            // both ways by hand: typing would end a binding, and a second copy (desktop and side panel) then writes old text back
            Component.onCompleted: text = WidgetData.notes
            Connections { target: WidgetData; function onNotesChanged() { if (edit.text !== WidgetData.notes) edit.text = WidgetData.notes } }
            onTextChanged: if (activeFocus) WidgetData.notes = text
            onCursorRectangleChanged: {
                if (cursorRectangle.y < flick.contentY) flick.contentY = cursorRectangle.y
                else if (cursorRectangle.y + cursorRectangle.height > flick.contentY + flick.height) flick.contentY = cursorRectangle.y + cursorRectangle.height - flick.height
            }
            Text { visible: edit.text === "" && !edit.activeFocus; text: "Write something down"; color: Qt.alpha(Theme.base, 0.65); font: edit.font }
        }
    }
}
