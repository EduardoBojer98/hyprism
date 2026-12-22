import Quickshell
import QtQuick
import QtQuick.Layouts

// Label and value lines in an open SettingsDeviceRow; a click (or Space / Enter) copies the value. Empty ones are left out.
ColumnLayout {
    id: facts
    property var items: []   // [label, value]
    property string copied   // the label just copied
    Layout.fillWidth: true
    Layout.leftMargin: 8
    Layout.rightMargin: 8
    spacing: 0
    Timer { id: done; interval: 1500; onTriggered: facts.copied = "" }

    Repeater {
        model: facts.items.filter(f => f[1])
        Rectangle {
            id: fact
            required property var modelData
            function copy() { Quickshell.execDetached(["wl-copy", "--", modelData[1]]); facts.copied = modelData[0]; done.restart() }
            Layout.fillWidth: true
            implicitHeight: Math.max(28, value.implicitHeight + 8, Theme.hit)
            radius: Theme.radiusSmall
            color: area.containsMouse ? Theme.fillHover : "transparent"
            activeFocusOnTab: true
            Keys.onSpacePressed: copy()
            Keys.onReturnPressed: copy()
            FocusRing {}
            Accessible.role: Accessible.Button
            Accessible.name: "Copy " + modelData[0] + ", " + modelData[1]
            Accessible.focusable: true
            Accessible.onPressAction: copy()
            Text {
                id: label
                anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                width: 130
                text: fact.modelData[0]
                elide: Text.ElideRight
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
            Text {
                id: value
                anchors { left: label.right; leftMargin: 8; right: mark.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: fact.modelData[1]
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontCaption; features: ({ "tnum": 1 }) }
            }
            Text {
                id: mark
                readonly property bool now: facts.copied === fact.modelData[0]
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                opacity: now || area.containsMouse || fact.activeFocus ? 1 : 0
                text: now ? "Copied" : "Copy"
                color: now ? Theme.accent : Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
            }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fact.copy() }
        }
    }
}
