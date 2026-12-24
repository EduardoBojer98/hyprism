import QtQuick

// The bell of the menu bar and the island: filled when there are notifications, crossed out during Do Not Disturb,
// the mode's own icon during a Focus mode. It rings once when something arrives.
Item {
    id: bell
    property color tone: Theme.barInk
    property int size: Theme.glyph + 2
    property int seen: Notifications.unread     // unread when last looked: more than that rings it
    implicitWidth: size; implicitHeight: size
    BarIcon {
        id: drawn
        visible: !Focus.mode
        kind: Notifications.dnd ? "bellOff" : "bell"; lit: Notifications.history.length > 0
        tone: bell.tone; size: bell.size
        transformOrigin: Item.Top
    }
    Text {
        visible: Focus.mode !== null
        anchors.centerIn: parent
        text: Focus.mode?.icon || "\u{F0594}"
        color: bell.tone
        font { family: Theme.iconFont; pixelSize: bell.size - 2 }
    }
    Component.onCompleted: seen = Notifications.unread   // a plain number from here on, not a binding
    Connections {
        target: Notifications
        function onUnreadChanged() {
            if (Notifications.unread > bell.seen && !Notifications.dnd && Theme.moves) ring.restart()
            bell.seen = Notifications.unread
        }
    }
    SequentialAnimation {
        id: ring
        NumberAnimation { target: drawn; property: "rotation"; to: 14; duration: Theme.animFast }
        NumberAnimation { target: drawn; property: "rotation"; to: -11; duration: Theme.animFast }
        NumberAnimation { target: drawn; property: "rotation"; to: 6; duration: Theme.animFast }
        NumberAnimation { target: drawn; property: "rotation"; to: 0; duration: Theme.anim }
    }
}
