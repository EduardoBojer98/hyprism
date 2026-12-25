import QtQuick

// Launcher part: one recent item or quick action on the home view; `at` is its keyboard index.
Rectangle {
    id: row
    property var item
    property int at
    readonly property bool current: Launcher.homeIndex === at
    height: Math.max(Theme.hit, Launcher.lineHeight)
    radius: Launcher.lineRadius
    color: current ? Theme.fillActive : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    LauncherLine { anchors.fill: parent; item: row.item; current: row.current }
    MouseArea {
        id: area
        Accessible.role: Accessible.ListItem
        Accessible.name: row.item.title
        Accessible.onPressAction: Launcher.activate(row.item)
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: Launcher.homeIndex = row.at
        onClicked: mouse => mouse.button === Qt.RightButton ? Launcher.menuFor(row.item, area, mouse.x, mouse.y) : Launcher.activate(row.item)
    }
}
