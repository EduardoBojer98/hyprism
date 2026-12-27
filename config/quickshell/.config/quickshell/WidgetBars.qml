import QtQuick

// Four little bars that dance while something plays, and rest when it stops.
Row {
    id: bars
    property bool playing: false
    property color tone: Theme.accent
    height: Theme.glyph
    spacing: 2
    Accessible.ignored: true
    Repeater {
        model: 4
        Rectangle {
            id: bar
            required property int index
            property real part: 0.25
            anchors.bottom: parent.bottom
            width: 3; height: Math.max(3, bars.height * part); radius: 1.5
            color: bars.tone
            SequentialAnimation on part {
                running: bars.playing && Theme.moves
                loops: Animation.Infinite
                onStopped: bar.part = 0.25
                NumberAnimation { to: [0.95, 0.6, 1, 0.75][bar.index]; duration: Theme.pulse * [0.5, 0.75, 0.42, 0.62][bar.index]; easing.type: Easing.InOutSine }
                NumberAnimation { to: [0.3, 0.2, 0.45, 0.25][bar.index]; duration: Theme.pulse * [0.6, 0.45, 0.7, 0.5][bar.index]; easing.type: Easing.InOutSine }
            }
        }
    }
}
