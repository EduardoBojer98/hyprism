import QtQuick
import QtQuick.Controls
import qs

// Notes: one yellow sheet of paper; what you type is kept (WidgetData).
WidgetBody {
    id: b
    ground: Theme.paper
    full: true
    Rectangle { id: strip; width: parent.width; height: Theme.spaceM; color: Qt.alpha(Theme.paperInk, 0.1) }   // the glued edge of the pad
    Repeater {   // its lines
        model: Math.floor(b.height / (edit.font.pixelSize * 1.45))
        Rectangle { required property int index; x: b.pad; width: b.width - b.pad * 2; y: flick.y + (index + 1) * edit.cursorRectangle.height - flick.contentY % Math.max(1, edit.cursorRectangle.height); height: 1; color: Qt.alpha(Theme.paperInk, 0.12); visible: y > strip.height && y < b.height - Theme.spaceS }
    }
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
            color: Theme.paperInk
            selectByMouse: true
            selectionColor: Theme.paperInk; selectedTextColor: Theme.paper
            font { family: Theme.font; pixelSize: Theme.fontSize + 1; weight: Font.Medium }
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
            Text { visible: edit.text === "" && !edit.activeFocus; text: "Write something down"; color: Qt.alpha(Theme.paperInk, 0.65); font: edit.font }
        }
    }
}
