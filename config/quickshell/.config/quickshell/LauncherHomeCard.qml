import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part: one of your most used apps on the home view, its icon over its name; `at` is its keyboard index.
Rectangle {
    id: card
    property var item
    property int at
    readonly property bool current: Launcher.homeIndex === at
    height: icon.height + name.height + Theme.spaceM * 2 + Theme.spaceS
    radius: Launcher.corner === 0 ? 0 : Theme.radiusSmall + 4
    color: current ? Theme.fillActive : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    IconImage {
        id: icon
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.spaceM }
        implicitSize: Theme.iconApp + Theme.spaceXs
        source: Quickshell.iconPath(card.item.icon ?? "", "application-x-executable")
        scale: area.pressed ? Theme.pressScale : 1
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
    }
    Text {
        id: name
        anchors { left: parent.left; right: parent.right; margins: Theme.spaceXs; top: icon.bottom; topMargin: Theme.spaceS }
        horizontalAlignment: Text.AlignHCenter
        text: card.item.title
        elide: Text.ElideRight
        color: card.current ? Theme.text : Theme.subtext
        font { family: Launcher.rowFont; pixelSize: Theme.fontLabel; weight: Font.Medium }
    }
    ToolTipText { shown: area.containsMouse && name.truncated; text: card.item.title }
    MouseArea {
        id: area
        Accessible.role: Accessible.ListItem
        Accessible.name: card.item.title
        Accessible.onPressAction: Launcher.activate(card.item)
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: Launcher.homeIndex = card.at
        onClicked: mouse => mouse.button === Qt.RightButton ? Launcher.menuFor(card.item, area, mouse.x, mouse.y) : Launcher.activate(card.item)
    }
}
