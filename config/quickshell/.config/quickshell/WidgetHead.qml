import QtQuick

// The top line of a widget: its sign in its colour, its name, and a quiet word at the end.
Item {
    id: head
    property string glyph
    property string title
    property string note
    property color tone: Theme.accent
    height: Math.max(sign.implicitHeight, name.implicitHeight)
    Text { id: sign; anchors.verticalCenter: parent.verticalCenter; text: head.glyph; color: head.tone; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
    WidgetLabel { id: name; anchors { left: sign.right; leftMargin: Theme.spaceS; right: word.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter } text: head.title; font.weight: Font.DemiBold }
    WidgetLabel { id: word; anchors { right: parent.right; verticalCenter: parent.verticalCenter } look: "caption"; text: head.note }
}
