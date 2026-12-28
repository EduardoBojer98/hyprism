import QtQuick
import QtQuick.Layouts

// The frame of a list (ControlCenterList.qml): its title with an on/off switch, the content, then a link to Settings. `back`
// puts a button before the title, for a list that covers the panel; `plain` leaves the frame to what it stands on.
Rectangle {
    id: drop
    property string title
    property bool switchOn: false
    property bool hasSwitch: true
    property string switchName: title
    property string settingsLabel
    property string settingsPage
    property bool back: false
    property bool plain: false
    property bool bare: false    // the block it opened from says its name and has its switch
    default property alias body: dropBody.data
    signal switched()
    signal closed()
    function focusBack() { if (back) backButton.forceActiveFocus(); else if (hasSwitch) sw.forceActiveFocus() }

    implicitHeight: dropCol.implicitHeight + 16
    radius: Theme.radiusLarge
    color: plain ? "transparent" : Theme.fill

    ColumnLayout {
        id: dropCol
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 4
        RowLayout {
            visible: !drop.bare
            Layout.fillWidth: true
            Layout.leftMargin: drop.back ? 0 : 6
            Layout.rightMargin: 4
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            spacing: Theme.spaceS
            IslandButton {
                id: backButton
                visible: drop.back
                plate: true
                size: Theme.ccWell; glyphSize: Theme.glyphL
                glyph: "\u{F0141}"
                label: "Back to the panel"
                activeFocusOnTab: visible
                Keys.onSpacePressed: clicked()
                Keys.onReturnPressed: clicked()
                FocusRing { radius: width / 2 }
                onClicked: drop.closed()
            }
            Text {
                Layout.fillWidth: true
                text: Tr.t(drop.title)
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold }
            }
            Toggle { id: sw; visible: drop.hasSwitch; checked: drop.switchOn; accessibleName: drop.switchName; onToggled: drop.switched() }
        }
        ColumnLayout { id: dropBody; Layout.fillWidth: true; spacing: 2 }
        ControlCenterSettingsLink { visible: drop.settingsLabel !== ""; label: drop.settingsLabel; page: drop.settingsPage }
    }
}
