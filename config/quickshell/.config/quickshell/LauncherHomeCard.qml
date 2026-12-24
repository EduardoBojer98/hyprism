import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part: one of your most used apps on the home view: its icon, its name and what it is; `at` is its keyboard index.
Rectangle {
    id: card
    property var item
    property int at
    readonly property bool current: Launcher.homeIndex === at
    height: Theme.iconApp + Theme.spaceM * 2
    radius: Launcher.corner === 0 ? 0 : Theme.radius
    color: area.containsMouse && !current ? Theme.fillHover : Theme.fill
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    LauncherSelection { on: card.current; radius: parent.radius; wash: true }
    IconImage {
        id: icon
        anchors { left: parent.left; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        implicitSize: Theme.iconApp - Theme.spaceS
        source: Quickshell.iconPath(card.item.icon ?? "", "application-x-executable")
    }
    Column {
        anchors { left: icon.right; leftMargin: Theme.spaceM; right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        spacing: 1
        Text {
            id: name
            width: parent.width
            text: card.item.title
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            maximumLineCount: 2
            color: Theme.text
            font { family: Launcher.rowFont; pixelSize: Theme.fontSize; weight: Font.DemiBold }
        }
        Text {
            visible: name.lineCount === 1 && !!card.item.subtitle && Config.launcher.subtitles
            width: parent.width
            text: card.item.subtitle ?? ""
            elide: Text.ElideRight
            color: Theme.subtext
            font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
        }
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
