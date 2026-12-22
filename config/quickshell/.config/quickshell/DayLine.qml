import QtQuick

// One day from midnight to midnight as a line, with stretches of it filled: Night Light's hours, a Focus mode's
// schedule. `spans` are [from, to] in minutes; one that ends before it starts runs past midnight.
Item {
    id: line
    property var spans: []
    property color fill: Theme.accent
    property int now: -1            // minutes since midnight: a mark there (-1 = none)
    property bool scale: true       // the hours under it
    property string label: ""
    readonly property var pieces: spans.reduce((all, s) => all.concat(s[0] <= s[1] ? [[s[0], s[1]]] : [[s[0], 1440], [0, s[1]]]), [])
    implicitHeight: scale ? 34 : 14
    Accessible.role: Accessible.Graphic
    Accessible.name: label
    Rectangle {
        id: track
        width: parent.width; height: 14
        radius: Theme.radius === 0 ? 0 : 4
        color: Theme.fillActive
        clip: true
        Repeater {
            model: line.pieces
            Rectangle {
                required property var modelData
                x: track.width * modelData[0] / 1440; width: track.width * (modelData[1] - modelData[0]) / 1440; height: track.height
                radius: track.radius
                color: line.fill
            }
        }
    }
    Rectangle { visible: line.now >= 0; x: line.width * line.now / 1440 - 1; y: -3; width: 2; height: track.height + 6; radius: 1; color: Theme.text }
    Repeater {
        model: line.scale ? [0, 6, 12, 18, 24] : []
        Text {
            required property int modelData
            x: Math.max(0, Math.min(line.width - width, line.width * modelData / 24 - width / 2))
            anchors.bottom: parent.bottom
            text: Sys.h24 ? String(modelData % 24).padStart(2, "0") + ":00" : (modelData % 12 || 12) + (modelData % 24 < 12 ? " am" : " pm")
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
        }
    }
}
