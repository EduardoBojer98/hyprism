import QtQuick
import QtQuick.Layouts

// A network, Bluetooth device or phone in a SettingGroup: icon, name, one status line, its main action on the right.
// A click on the row (or Space / Enter on it) opens the details put inside it. The page keeps which row is open.
ColumnLayout {
    id: row
    property string glyph
    property string title
    property string status
    property string tail                 // a small glyph before the action: a lock, a battery
    property bool selected: false        // in use: accent icon (the status line says so too)
    property bool warn: false            // the status line is a problem
    property bool open: false
    property alias actions: slot.data
    default property alias details: body.data
    signal toggled()

    Layout.fillWidth: true
    spacing: 0

    Item {
        Layout.fillWidth: true
        implicitHeight: Math.max(56, texts.implicitHeight + 20, slot.implicitHeight + 20)

        Rectangle {
            id: head
            anchors { fill: parent; margins: 3 }
            radius: Math.max(0, Theme.radius - 3)
            color: area.containsMouse ? Theme.fillHover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            activeFocusOnTab: true
            Keys.onSpacePressed: row.toggled()
            Keys.onReturnPressed: row.toggled()
            FocusRing {}
            Accessible.role: Accessible.Button
            Accessible.name: row.title + ", " + row.status + (row.open ? ", hide details" : ", show details")
            Accessible.focusable: true
            Accessible.onPressAction: row.toggled()
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.toggled() }
        }
        Rectangle {
            id: badge
            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            width: 32; height: 32
            radius: Theme.radius === 0 ? 0 : 16
            color: row.selected ? Theme.accent : Theme.fillActive
            Text {
                anchors.centerIn: parent
                text: row.glyph
                color: row.selected ? Theme.accentText : Theme.text
                font { family: Theme.iconFont; pixelSize: Theme.glyph }
            }
        }
        Column {
            id: texts
            anchors { left: badge.right; leftMargin: 12; right: tailText.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            Text {
                width: parent.width
                text: row.title
                textFormat: Text.PlainText   // names come from other people's devices
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontLabel; weight: row.selected ? Font.DemiBold : Font.Medium }
            }
            Text {
                width: parent.width
                text: row.status
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: row.warn ? Theme.warning : Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
        }
        Row {
            id: slot
            anchors { right: chevron.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 8
        }
        Text {
            id: tailText
            anchors { right: slot.left; rightMargin: text ? 12 : 0; verticalCenter: parent.verticalCenter }
            text: row.tail
            color: Theme.subtext
            font { family: Theme.iconFont; pixelSize: Theme.glyphS }
        }
        Chevron { id: chevron; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } open: row.open }
    }

    ColumnLayout {   // starts under the name: its rows bring 16 px of their own
        id: body
        visible: row.open
        Layout.fillWidth: true
        Layout.leftMargin: 42
        Layout.bottomMargin: 10
        spacing: 0
    }
}
