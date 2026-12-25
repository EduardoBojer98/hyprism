import QtQuick

// Launcher part: one app or recent item on the home view, with the number that opens it (Alt+1…); `at` is its keyboard index.
Rectangle {
    id: row
    property var item
    property int at
    readonly property bool current: Launcher.homeIndex === at
    height: Math.max(Theme.hit, Launcher.lineHeight)
    radius: Launcher.lineRadius
    color: current ? Theme.fillActive : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    LauncherLine { anchors { fill: parent; rightMargin: number.width + Theme.spaceS } item: row.item; current: row.current }
    Text {
        id: number
        anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        text: row.at + 1
        color: row.current ? Theme.subtext : Theme.muted
        font { family: Launcher.rowFont; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
    }
    MouseArea {
        id: area
        Accessible.role: Accessible.ListItem
        Accessible.name: row.item.title
        Accessible.onPressAction: Launcher.activate(row.item)
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: Launcher.point(area, () => { Launcher.homeIndex = row.at })
        onPositionChanged: Launcher.point(area, () => { Launcher.homeIndex = row.at })
        onClicked: mouse => mouse.button === Qt.RightButton ? Launcher.menuFor(row.item, area, mouse.x, mouse.y) : Launcher.activate(row.item)
    }
}
