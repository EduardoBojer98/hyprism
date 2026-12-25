import QtQuick

// Launcher part: one quick action on the home view, a button with its glyph (in the accent while a toggle is on) and
// name; `at` is its keyboard index.
Rectangle {
    id: button
    property var item
    property int at
    readonly property bool current: Launcher.homeIndex === at
    height: Math.max(Theme.hit, Theme.rowHeight)
    radius: Launcher.lineRadius
    color: current ? Theme.fillActive : Theme.fill
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    Row {
        id: body
        anchors.centerIn: parent
        spacing: Theme.spaceS
        Text {
            id: glyph
            anchors.verticalCenter: parent.verticalCenter
            text: button.item.glyph ?? ""
            color: button.current || button.item.subtitle === "On" ? Theme.accent : Theme.subtext
            font { family: Theme.iconFont; pixelSize: Theme.glyph }
        }
        Text {
            id: name
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, button.width - glyph.width - body.spacing - Theme.spaceS * 2)
            text: button.item.title
            elide: Text.ElideRight
            color: Theme.text
            font { family: Launcher.rowFont; pixelSize: Theme.fontLabel; weight: Font.Medium }
        }
    }
    ToolTipText { shown: area.containsMouse && name.truncated; text: button.item.title }
    MouseArea {
        id: area
        Accessible.role: Accessible.Button
        Accessible.name: button.item.title + (["On", "Off"].includes(button.item.subtitle) ? ": " + button.item.subtitle : "")
        Accessible.onPressAction: Launcher.activate(button.item)
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Launcher.point(area, () => { Launcher.homeIndex = button.at })
        onPositionChanged: Launcher.point(area, () => { Launcher.homeIndex = button.at })
        onClicked: Launcher.activate(button.item)
    }
}
