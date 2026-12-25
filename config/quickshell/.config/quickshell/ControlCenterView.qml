import Quickshell
import QtQuick
import QtQuick.Layouts

// The Control Center, host-agnostic (ControlCenter.qml puts it in a popup; a pill or the island can show it the
// same way), built like IslandNotifications: the battery big (the Wi-Fi glyph without one), how long it lasts and what is
// connected, Settings / Lock / Power as round buttons at its end, then the sections in the order Settings gives
// them (ControlCenterBody), and a foot of the user's shortcuts (ControlCenterShortcuts).
//
//   Plugged in, 59%            settings lock power        (cards; the other layouts keep the battery as a big figure)
//   large tiles | volume | brightness
//   round switches · media · power mode
//   shortcut · shortcut · …                   ✎
Item {
    id: v
    property var host: null             // the PanelState of the surface it sits in
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // an action asks the surface to go (the foot, lock, power)

    readonly property int pad: ControlCenter.pad
    readonly property alias list: body

    implicitWidth: ControlCenter.customWidth
    implicitHeight: col.implicitHeight + pad * 2

    // "2:40": what is left of the battery, or until it is full (UPower needs a minute to know)
    function clock(s) { return Math.floor(s / 3600) + ":" + String(Math.floor(s / 60) % 60).padStart(2, "0") }
    readonly property string power: {
        const b = Sys.battery
        if (!Sys.hasBattery) return "Controls"
        if (Sys.charging) return b.timeToFull > 0 ? "Full in " + clock(b.timeToFull) : "Charging"
        if (Sys.plugged) return Sys.batteryPct >= 99 ? "Full" : "Plugged in"
        return b.timeToEmpty > 0 ? clock(b.timeToEmpty) + " left" : "On battery"
    }

    // cards: the line under it, only what the title leaves out
    readonly property string sub: [Sys.hasBattery && Sys.plugged && !Sys.charging && Sys.batteryPct < 99 ? "Not charging" : "",
                                   Config.controlCenter.showHardware && !isNaN(Sensors.cpu) ? "CPU " + Math.round(Sensors.cpu) + "\u00B0" : ""].filter(x => x).join(" \u00B7 ")

    function key(event) { return false }   // the tiles and sliders take Tab and their own keys

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: v.pad }
        spacing: ControlCenter.groupGap

        // ---- the battery, what is connected, and the panel's own buttons ---------------------------------------
        PanelPart {
            shown: v.shown; order: 0
            Item {
                id: head
                width: parent.width
                height: ControlCenter.cards ? Math.max(words.implicitHeight, buttons.implicitHeight) : figure.implicitHeight
                Column {   // cards: a quiet line, the block under it is the loud part
                    id: words
                    visible: ControlCenter.cards
                    anchors { left: parent.left; leftMargin: Theme.spaceXs; right: buttons.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width
                        text: v.power + (Sys.hasBattery ? ", " + Sys.batteryPct + "%" : "")
                        elide: Text.ElideRight
                        color: Sys.batteryLow ? Theme.error : Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold; features: { "tnum": 1 } }
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width
                        text: v.sub
                        elide: Text.ElideRight
                        color: Sensors.cpu >= 90 ? Theme.warning : Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
                    }
                }
                PanelHead {
                    id: figure
                    visible: !ControlCenter.cards
                    width: parent.width
                    big: Sys.hasBattery ? Sys.batteryPct + "%" : ""
                    glyph: "\u{F05A9}"
                    figureColor: Sys.hasBattery ? (Sys.batteryLow ? Theme.error : Sys.charging ? Theme.success : Theme.accent) : Theme.accent
                    title: v.power
                    sub: [ControlCenter.items.wifi.status, Sys.adapter?.enabled ? "Bluetooth" : ""].filter(x => x).join(" \u00B7 ")
                    Item { width: buttons.implicitWidth; height: 1 }   // room for the buttons
                }
                Row {   // the panel's own actions, as round buttons at the head's end
                    id: buttons
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: ControlCenter.cards ? Theme.spaceXs : 2
                    IslandButton { plate: ControlCenter.cards; size: Theme.ccWell; glyphSize: Theme.glyph; glyph: "\u{F0493}"; label: "Settings"; onClicked: { v.close(); SettingsApp.show("") } }
                    IslandButton { plate: ControlCenter.cards; size: Theme.ccWell; glyphSize: Theme.glyph; glyph: "\u{F033E}"; label: "Lock"; onClicked: { v.close(); Quickshell.execDetached(["loginctl", "lock-session"]) } }
                    IslandButton { plate: ControlCenter.cards; size: Theme.ccWell; glyphSize: Theme.glyph; glyph: "\u{F0425}"; label: "Power"; onClicked: { v.close(); PowerMenu.show() } }
                }
            }
            ControlCenterPiece { over: head; host: v.host; kind: "cc-head"; what: "head"; name: "Battery and temperature"; radius: Theme.radiusSmall }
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
            ControlCenterShortcuts { width: parent.width; host: v.host; onActivated: v.close() }
        }
    }
}
