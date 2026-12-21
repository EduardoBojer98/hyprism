import Quickshell
import QtQuick
import QtQuick.Layouts

// The Control Center, host-agnostic (ControlCenter.qml puts it in a popup; a pill or the island can show it the
// same way), built like IslandNotifications: the battery big (the Wi-Fi glyph without one), the title and what is
// connected, Arrange / Lock / Power as pills under it, then the sections in the order Settings gives
// them (ControlCenterBody), and a link to the settings.
//
//   87%  Control Center
//        Home · Bluetooth · Balanced
//   (Arrange) (Lock) (Power)
//   tiles · sliders · buttons · media · power mode
//                              ⚙ Control Center settings
Item {
    id: v
    property var host: null             // the PanelState of the surface it sits in
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // an action asks the surface to go (the foot, lock, power, arrange)

    readonly property int pad: ControlCenter.pad
    readonly property alias list: body

    implicitWidth: ControlCenter.customWidth
    implicitHeight: col.implicitHeight + pad * 2

    function key(event) { return false }   // the tiles and sliders take Tab and their own keys

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: v.pad }
        spacing: ControlCenter.groupGap

        // ---- the battery, what is connected, and the panel's own buttons ---------------------------------------
        PanelPart {
            shown: v.shown; order: 0
            PanelHead {
                width: parent.width
                big: Sys.hasBattery ? Sys.batteryPct + "%" : ""
                glyph: "\u{F05A9}"
                figureColor: Sys.hasBattery ? (Sys.batteryLow ? Theme.error : Sys.charging ? Theme.success : Theme.accent) : Theme.accent
                title: "Control Center"
                sub: [ControlCenter.items.wifi.status, Sys.adapter?.enabled ? "Bluetooth" : "",
                      ["Silent", "Balanced", "Performance"][PowerMode.profile] ?? ""].filter(x => x).join(" \u00B7 ")
            }
        }

        // ---- the panel's own actions ---------------------------------------------------------------------------
        PanelPart {
            shown: v.shown; order: 1
            Row {
                spacing: Theme.spaceS
                PillButton { text: "Arrange"; onClicked: { v.close(); SettingsApp.show("controlcenter") } }
                PillButton { text: "Lock"; onClicked: { v.close(); Quickshell.execDetached(["loginctl", "lock-session"]) } }
                PillButton { text: "Power"; onClicked: { v.close(); PowerMenu.show() } }
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.stroke }

        ControlCenterBody {
            id: body
            Layout.fillWidth: true
            host: v.host
            shown: v.shown
            orderBase: 1
            footer: false
        }

        PanelPart {
            shown: v.shown; order: 5
            PanelFoot { width: parent.width; page: "controlcenter"; label: "Control Center settings"; onActivated: v.close() }
        }
    }
}
