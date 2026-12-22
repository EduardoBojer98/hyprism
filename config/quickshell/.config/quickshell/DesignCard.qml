import QtQuick
import QtQuick.Layouts

// One of a few designs to choose from, drawn as the thing it gives (Settings > Lock Screen, Power Menu):
//   DesignCard { modelData: { id, name, hint }; chosen: …; onPicked: …; LockPreview { anchors.fill: parent; … } }
Item {
    id: card
    required property var modelData
    property bool chosen: false
    default property alias picture: pic.data
    signal picked()

    Layout.fillWidth: true
    Layout.preferredWidth: 1   // equal shares, whatever the hints' length
    Layout.alignment: Qt.AlignTop
    implicitHeight: words.y + words.height
    activeFocusOnTab: true
    Keys.onReturnPressed: picked()
    Keys.onSpacePressed: picked()
    Accessible.role: Accessible.RadioButton
    Accessible.name: modelData.name
    Accessible.description: modelData.hint
    Accessible.checked: chosen
    Accessible.onPressAction: picked()
    Item {
        id: pic
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 4 }
        height: Math.round(width * 10 / 16)
    }
    Rectangle {
        anchors { fill: pic; margins: card.chosen ? -4 : 0 }
        radius: Theme.radiusSmall + (card.chosen && Theme.radiusSmall > 0 ? 4 : 0)
        color: "transparent"
        border { color: card.chosen ? Theme.accent : area.containsMouse ? Theme.strokeStrong : Theme.stroke; width: card.chosen ? 2 : 1 }
        FocusRing { visible: card.activeFocus }
    }
    Column {
        id: words
        anchors { left: pic.left; right: pic.right; top: pic.bottom; topMargin: Theme.spaceM }
        spacing: 2
        Text {
            width: parent.width
            text: card.modelData.name
            color: card.chosen ? Theme.accent : Theme.text
            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
        }
        Text {
            width: parent.width
            text: card.modelData.hint
            wrapMode: Text.Wrap
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.picked() }
}
