import QtQuick

// How far along a copy or download is, as a thin bar.
Rectangle {
    id: bar
    required property var of
    visible: of.progress >= 0
    implicitHeight: 4
    radius: Theme.radius === 0 ? 0 : 2
    color: Theme.fillActive
    Accessible.role: Accessible.ProgressBar
    Accessible.name: Math.round(of.progress * 100) + "%"
    Rectangle {
        width: parent.width * Math.max(0, bar.of.progress); height: parent.height; radius: parent.radius
        color: Theme.accent
        Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    }
}
