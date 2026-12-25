import QtQuick

// A round glyph button on the island: a soft plate on hover, a small press (scale), the island's ink.
// `filled`: the main action (play / pause), an ink disc with the glyph cut out of it.
Item {
    id: b
    property string glyph
    property string label                       // for screen readers
    property int size: 36
    property int glyphSize: Theme.glyphL
    property bool filled: false
    property bool plate: false                  // the soft plate stays, for buttons that stand alone
    signal clicked()

    implicitWidth: size
    implicitHeight: size
    opacity: enabled ? 1 : 0.35
    scale: area.pressed && Theme.moves ? 0.9 : 1
    Behavior on scale { NumberAnimation { duration: area.pressed ? Theme.islandPressIn : Theme.islandPressOut; easing.type: Theme.easing } }

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: if (enabled) clicked()

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: b.filled ? Theme.islandInk : area.pressed ? Theme.islandFillStrong : area.containsMouse ? (b.plate ? Theme.islandFillStrong : Theme.islandFill) : b.plate ? Theme.islandFill : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
    Text {
        anchors.centerIn: parent
        text: b.glyph
        color: b.filled ? Theme.islandGround : Theme.islandInk
        font { family: Theme.iconFont; pixelSize: b.glyphSize }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
