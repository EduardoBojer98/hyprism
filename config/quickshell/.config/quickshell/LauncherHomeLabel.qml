import QtQuick

// Launcher part: a small section heading over result groups. A theme with
// launcher.labels "rule" (Monolith) sets it as a pane title: the name in the second accent, a hairline to the edge.
Item {
    id: label
    property alias text: name.text
    property real leftPad: Theme.spaceS   // the home view's edge (spaceM) plus this lines up with the lens and the rows
    property real topPad: Theme.spaceS   // more air above a heading than below it
    property real bottomPad: 0
    width: parent ? parent.width : 0
    implicitHeight: name.implicitHeight + topPad + bottomPad
    height: implicitHeight

    Text {
        id: name
        x: label.leftPad
        y: label.topPad
        color: Launcher.ruled ? Theme.accent2 : Theme.subtext
        font { family: Launcher.rowFont; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
    }
    Rectangle {
        visible: Launcher.ruled
        anchors { left: name.right; leftMargin: Theme.spaceS; right: parent.right; rightMargin: Theme.spaceM; verticalCenter: name.verticalCenter }
        height: 1
        color: Qt.alpha(Theme.accent2, 0.35)
    }
}
