import QtQuick
import QtQuick.Layouts

// How full something is: a track and its fill, coloured by the reading's level ("", "!", "!!").
Rectangle {
    property real part: 0          // 0..1
    property string flag: ""
    Layout.fillWidth: true
    implicitHeight: 6
    radius: Math.min(height / 2, Theme.radiusSmall)
    color: Theme.fillHover
    Rectangle {
        width: Math.max(height, parent.width * Math.min(1, Math.max(0, parent.part)))
        height: parent.height; radius: parent.radius
        color: Sensors.fillTone(parent.flag)
        Behavior on width { NumberAnimation { duration: Theme.anim } }
    }
}
