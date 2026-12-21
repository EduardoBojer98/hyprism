import Quickshell
import QtQuick
import QtQuick.Layouts

// The Control Center, host-agnostic (ControlCenter.qml puts it in a popup; a pill or the island can show it the
// same way), built like IslandNotifications: the battery big (the Wi-Fi glyph without one), the title and what is
// connected, Arrange / Lock / Power as round buttons at its end, then the sections in the order Settings gives
// them (ControlCenterBody), and a link to the settings.
//
//   87%  Control Center
//        Home · Bluetooth · Balanced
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
                title: "Controls"
                sub: [ControlCenter.items.wifi.status, Sys.adapter?.enabled ? "Bluetooth" : "",
                      ["Silent", "Balanced", "Performance"][PowerMode.profile] ?? ""].filter(x => x).join(" \u00B7 ")
                Row {   // the panel's own actions, as round buttons at the head's end: no row of pills under it
                    spacing: 2
                    IslandButton { size: Theme.ccWell - Theme.spaceXs; glyphSize: Theme.glyph; glyph: "\u{F03EB}"; label: "Arrange the Control Center"; onClicked: { v.close(); SettingsApp.show("controlcenter") } }
                    IslandButton { size: Theme.ccWell - Theme.spaceXs; glyphSize: Theme.glyph; glyph: "\u{F033E}"; label: "Lock"; onClicked: { v.close(); Quickshell.execDetached(["loginctl", "lock-session"]) } }
                    IslandButton { size: Theme.ccWell - Theme.spaceXs; glyphSize: Theme.glyph; glyph: "\u{F0425}"; label: "Power"; onClicked: { v.close(); PowerMenu.show() } }
                }
            }
        }

        ControlCenterBody {
            id: body
            Layout.fillWidth: true
            host: v.host
            shown: v.shown
            orderBase: 0
            footer: false
        }

        PanelPart {
            shown: v.shown; order: 5
            PanelFoot { width: parent.width; page: "controlcenter"; label: "Control Center settings"; onActivated: v.close() }
        }
    }
}
