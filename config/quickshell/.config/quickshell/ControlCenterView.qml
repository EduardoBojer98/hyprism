import Quickshell
import QtQuick
import QtQuick.Layouts

// The Control Center as the island shows it (ControlCenter.view is its `host`): a head with how long the battery lasts and the
// panel's own buttons, then the blocks (ControlCenterGrid.qml). Editing (the pencil) turns the head into Undo and Done and
// adds the blocks that are not on it, and the layouts, under them.
Item {
    id: v
    property var host: null             // the PanelState of the surface it sits in
    property bool shown: false          // the surface is open: its parts arrive in turn
    signal close()                      // an action asks the surface to go (lock, power, Settings)
    readonly property int pad: ControlCenter.pad
    readonly property bool editing: host?.editing ?? false
    readonly property var layoutIds: Object.keys(ControlCenter.layouts)

    implicitWidth: grid.implicitWidth + pad * 2
    implicitHeight: col.implicitHeight + pad * 2

    // "2:40": what is left of the battery, or until it is full (UPower needs a minute to know)
    function clock(s) { return Math.floor(s / 3600) + ":" + String(Math.floor(s / 60) % 60).padStart(2, "0") }
    readonly property string power: {
        const b = Sys.battery
        if (!Sys.hasBattery) return ""
        if (Sys.charging) return b.timeToFull > 0 ? "Full in " + clock(b.timeToFull) : "Charging"
        if (Sys.plugged) return Sys.batteryPct >= 99 ? "Full" : "Plugged in"
        return b.timeToEmpty > 0 ? clock(b.timeToEmpty) + " left" : "On battery"
    }
    readonly property string cpu: Config.controlCenter.showHardware && !isNaN(Sensors.cpu) ? "CPU " + Math.round(Sensors.cpu) + "\u00B0" : ""

    // Escape goes back one step: the open list, then editing; the island closes the panel after that
    function key(event) {
        if (event.key !== Qt.Key_Escape || !host) return false
        if (host.expanded !== "") host.expanded = ""
        else if (host.editing) host.editing = false
        else return false
        return true
    }

    // the island only hears the keys while nothing in here has the focus
    Keys.onEscapePressed: e => { if (!key(e)) close() }

    component HeadButton: IslandButton {
        plate: true
        size: Theme.ccWell
        glyphSize: Theme.glyph
        activeFocusOnTab: visible
        Keys.onSpacePressed: clicked()
        Keys.onReturnPressed: clicked()
        FocusRing { radius: width / 2 }
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: v.pad }
        spacing: Theme.spaceM

        PanelPart {
            shown: v.shown; order: 0
            Item {
                width: parent.width
                height: Math.max(words.implicitHeight, buttons.implicitHeight)
                FontMetrics { id: metrics; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                Column {
                    id: words
                    anchors { left: parent.left; leftMargin: Theme.spaceXs; right: buttons.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width
                        text: v.editing ? "Edit blocks" : Sys.hasBattery ? Sys.batteryPct + "%" : "Controls"
                        elide: Text.ElideRight
                        color: Sys.batteryLow && !v.editing ? Theme.error : Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold; features: { "tnum": 1 } }
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width
                        readonly property bool hot: v.cpu !== "" && Sensors.cpu >= 90
                        readonly property string both: [v.power, v.cpu].filter(x => x).join(", ")   // the temperature only where it fits
                        text: v.editing ? "Drag to move or resize" : !v.power || metrics.advanceWidth(both) <= width ? both : hot ? v.cpu : v.power
                        elide: Text.ElideRight
                        color: hot && !v.editing ? Theme.warning : Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
                    }
                }
                Row {
                    id: buttons
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: Theme.spaceXs
                    HeadButton { visible: !v.editing; glyph: "\u{F03EB}"; label: "Edit blocks"; onClicked: ControlCenter.edit() }
                    HeadButton { visible: !v.editing; glyph: "\u{F0493}"; label: "Settings"; onClicked: { v.close(); SettingsApp.show("") } }
                    HeadButton { visible: !v.editing; glyph: "\u{F033E}"; label: "Lock"; onClicked: { v.close(); Quickshell.execDetached(["loginctl", "lock-session"]) } }
                    HeadButton { visible: !v.editing; glyph: "\u{F0425}"; label: "Power"; onClicked: { v.close(); PowerMenu.show() } }
                    HeadButton { visible: v.editing; enabled: ControlCenter.undos.length > 0; glyph: "\u{F054C}"; label: "Undo"; onClicked: ControlCenter.undo() }
                    PillButton { visible: v.editing; anchors.verticalCenter: parent.verticalCenter; text: "Done"; primary: true; onClicked: v.host.editing = false }
                }
            }
        }

        PanelPart {
            shown: v.shown; order: 1
            ControlCenterGrid { id: grid; width: implicitWidth; height: implicitHeight; host: v.host }
        }

        PanelPart {
            shown: v.shown; order: 2
            visible: v.editing
            ColumnLayout {
                width: parent.width
                spacing: Theme.spaceM
                Flow {
                    Layout.fillWidth: true
                    spacing: Theme.spaceXs + 2
                    Repeater {
                        model: ScriptModel { values: ControlCenter.unused }
                        ControlCenterChip { required property string modelData; blockId: modelData }
                    }
                    PillButton { text: "Apps and actions\u2026"; onClicked: { v.close(); SettingsApp.show("controlcenter") } }
                }
                ControlCenterSegmented {
                    options: v.layoutIds.map(l => ControlCenter.layouts[l].name)
                    current: v.layoutIds.indexOf(ControlCenter.layout)
                    accessibleName: "Layout"
                    onPicked: i => Config.set("controlCenter", "layout", v.layoutIds[i])
                }
            }
        }
    }
}
