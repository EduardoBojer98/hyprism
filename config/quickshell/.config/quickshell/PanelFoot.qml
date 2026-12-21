import QtQuick
import QtQuick.Layouts

// A panel's foot, the same in every panel as in the calendar: "⚙ <topic> settings", right-aligned, opening that
// Settings page. `activated` fires first, so the panel can close itself.
//   PanelFoot { page: "weather"; label: "Weather settings"; onActivated: popup.hide() }
Item {
    id: foot
    property string page
    property string label: "Settings"
    signal activated()

    Layout.fillWidth: true
    implicitHeight: Theme.controlHeight
    implicitWidth: chip.implicitWidth
    Chip {
        id: chip
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        icon: "\u{F0493}"
        label: foot.label
        onClicked: { foot.activated(); SettingsApp.show(foot.page) }
    }
}
