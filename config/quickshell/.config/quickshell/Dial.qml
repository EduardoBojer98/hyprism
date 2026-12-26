import QtQuick

// A clock's face: a plain disc with marks and hands (the dock's Clock, the Clock and World clock widgets).
Rectangle {
    id: dial
    property int hours: 0
    property int minutes: 0
    property real seconds: -1          // -1: no seconds hand
    property real creep: 0             // the minute hand's way to the next minute, 0..1
    property color face: Theme.text
    property color ink: Theme.base
    property bool numerals: false
    property real spin: 1              // 0 -> 1: the hands sweep once round and land back on the time
    readonly property real r: width / 2
    height: width; radius: r
    color: face
    Repeater {   // twelve marks, the quarters longer; with numerals sixty fine ones
        model: dial.numerals ? 60 : 12
        Rectangle {
            required property int index
            readonly property bool major: index % (dial.numerals ? 5 : 3) === 0
            width: Math.max(1, dial.width * (dial.numerals ? 0.008 : major ? 0.047 : 0.03)); height: dial.r * (dial.numerals ? (major ? 0.09 : 0.05) : major ? 0.2 : 0.11)
            x: dial.r - width / 2; y: dial.r * (dial.numerals ? 0.05 : 0.1)
            color: Qt.alpha(dial.ink, major ? 0.85 : 0.4)
            antialiasing: true
            transform: Rotation { origin.x: width / 2; origin.y: dial.r - y; angle: index * (dial.numerals ? 6 : 30) }
        }
    }
    Repeater {
        model: dial.numerals ? 12 : 0
        Text {
            required property int index
            readonly property real a: (index + 1) * Math.PI / 6
            x: dial.r + Math.sin(a) * dial.r * 0.74 - width / 2; y: dial.r - Math.cos(a) * dial.r * 0.74 - height / 2
            text: index + 1
            color: dial.ink
            font { family: Theme.font; pixelSize: Math.round(dial.width * 0.105); weight: Font.DemiBold; features: { "tnum": 1 } }
        }
    }
    component Hand: Rectangle {
        property real length: 0.5
        property real thick: 0.06
        property real turn: 0
        width: Math.max(1.5, dial.width * thick); height: dial.r * length + width
        radius: width / 2
        x: dial.r - width / 2; y: dial.r - dial.r * length
        color: dial.ink
        antialiasing: true
        transform: Rotation { origin.x: width / 2; origin.y: dial.r * length; angle: turn }
    }
    Hand { length: 0.48; thick: dial.numerals ? 0.05 : 0.1; turn: (dial.hours % 12 + dial.minutes / 60) * 30 + (dial.spin < 1 ? dial.spin * 360 : 0) }
    Hand { length: 0.74; thick: dial.numerals ? 0.035 : 0.065; turn: (dial.minutes + dial.creep) * 6 + (dial.spin < 1 ? dial.spin * 720 : 0) }
    Hand { visible: dial.seconds >= 0; length: 0.84; thick: 0.012; turn: dial.seconds * 6; color: pin.color }
    Rectangle {
        id: pin
        anchors.centerIn: parent
        width: Math.max(4, Math.round(dial.width * (dial.numerals ? 0.07 : 0.14))); height: width; radius: width / 2
        // the accent is made for the theme's ground, and the face is often its opposite
        readonly property bool bright: Qt.color(dial.face).hslLightness > 0.5
        color: Theme.light === bright ? Theme.accent : bright ? Qt.darker(Theme.accent, 1.35) : Qt.lighter(Theme.accent, 2)
        border { width: 1; color: dial.ink }
    }
}
