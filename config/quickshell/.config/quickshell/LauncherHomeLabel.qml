import QtQuick

// Launcher part: a small section heading on the home view and over result groups, set in small caps so it reads
// as a heading and not as one more row, with a hairline after it. A theme with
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
        font { family: Launcher.rowFont; pixelSize: Theme.fontCaption; weight: Font.DemiBold; capitalization: Font.AllUppercase; letterSpacing: 0.8 }
    }
    Rectangle {
        // every heading runs a hairline to the edge (the island views' sections do); Monolith's is its accent
        anchors { left: name.right; leftMargin: Theme.spaceS; right: parent.right; rightMargin: Theme.spaceM; verticalCenter: name.verticalCenter }
        height: 1
        color: Launcher.ruled ? Qt.alpha(Theme.accent2, 0.35) : Theme.stroke
    }
}
