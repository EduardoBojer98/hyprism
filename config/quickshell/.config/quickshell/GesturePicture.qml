import QtQuick

// Three fingers on a touchpad and the way they go, for Settings > Mouse & Touchpad.
Rectangle {
    id: pic
    property bool sideways: true
    width: 84; height: 52
    radius: Theme.radiusSmall
    color: Theme.fill
    border { color: Theme.stroke; width: 1 }
    Row {
        id: tips
        property real go: 0
        x: (parent.width - width) / 2 + (pic.sideways ? go : 0)
        y: (parent.height - height) / 2 - (pic.sideways ? 0 : go)
        spacing: 4
        Repeater { model: 3; Rectangle { required property int index; y: index === 1 ? -3 : 0; width: 10; height: 10; radius: 5; color: Theme.accent } }
        SequentialAnimation on go {
            running: Theme.moves && hover.hovered
            loops: Animation.Infinite
            onRunningChanged: if (!running) tips.go = 0
            NumberAnimation { from: -14; to: 14; duration: Theme.pulse; easing.type: Theme.easing }
            PauseAnimation { duration: Theme.anim }
        }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
        text: pic.sideways ? "\u{F0E73}" : "\u{F005D}"
        color: Theme.subtext
        font { family: Theme.iconFont; pixelSize: Theme.fontCaption }
    }
    HoverHandler { id: hover }
}
