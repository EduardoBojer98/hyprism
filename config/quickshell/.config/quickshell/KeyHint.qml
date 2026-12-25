import QtQuick

// A small key cap beside what the key does (the launcher's foot and its detail pane); empty text shows nothing.
Rectangle {
    property alias text: cap.text
    visible: cap.text !== ""
    width: visible ? Math.max(height, cap.implicitWidth + Theme.spaceS + 2) : 0
    height: cap.implicitHeight + Theme.spaceXs
    radius: Theme.radius === 0 ? 0 : 6
    color: Theme.fill
    Text {
        id: cap
        anchors.centerIn: parent
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.Medium }
    }
}
