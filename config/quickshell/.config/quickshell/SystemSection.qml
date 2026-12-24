import QtQuick
import QtQuick.Layouts

// A titled block of the system dropdown: its name on the left, a figure or a link on the right, then its content.
ColumnLayout {
    id: sec
    property string title
    property string value: ""
    property string flag: ""
    property bool link: false        // the value is a button
    signal clicked()
    default property alias content: inner.data

    Layout.fillWidth: true
    spacing: Theme.spaceS
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceS
        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: sec.title; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold } }
        Text {
            id: end
            visible: text !== ""
            text: sec.value + sec.flag
            color: sec.link ? (Theme.accentLikeError ? Theme.text : Theme.accent) : sec.flag ? Sensors.flagTone(sec.flag) : Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption; weight: sec.link ? Font.DemiBold : Font.Normal; underline: area.containsMouse; features: { "tnum": 1 } }
            activeFocusOnTab: sec.link
            Keys.onSpacePressed: sec.clicked()
            Keys.onReturnPressed: sec.clicked()
            FocusRing { visible: end.activeFocus }
            Accessible.role: sec.link ? Accessible.Button : Accessible.StaticText
            Accessible.name: sec.value
            Accessible.onPressAction: if (sec.link) sec.clicked()
            MouseArea { id: area; anchors.fill: parent; anchors.margins: -Theme.spaceXs; enabled: sec.link; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sec.clicked() }
        }
    }
    ColumnLayout { id: inner; Layout.fillWidth: true; spacing: Theme.spaceS }
}
