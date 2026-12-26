import QtQuick

// A line on a widget that does something when clicked: hover plate, focus ring, keys and a name for a screen reader.
Rectangle {
    id: row
    property string label
    readonly property bool lit: area.containsMouse
    default property alias content: slot.data
    signal clicked()
    radius: Theme.radiusSmall
    color: area.pressed ? Theme.fillActive : area.containsMouse ? Theme.fillHover : "transparent"
    activeFocusOnTab: enabled
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: true
    Accessible.onPressAction: clicked()
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.clicked() }
    Item { id: slot; anchors.fill: parent }
    FocusRing {}
}
