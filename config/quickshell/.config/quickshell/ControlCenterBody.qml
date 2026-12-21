import Quickshell
import QtQuick
import QtQuick.Layouts

// The Control Center's contents: its sections in the order Settings gives them, then a footer with the battery
// and the panel's own buttons (Arrange, Settings, Lock, Power). Used by ControlCenter.qml for the panel and by
// Settings > Control Center as a live preview (with its own PanelState and `enabled: false`).
ColumnLayout {
    id: body
    property var host: null   // the PanelState of the panel it sits in
    property bool shown: true  // the panel is open: its parts arrive in turn (the Settings preview is always shown)
    property int orderBase: 0  // the first order its sections take (ControlCenterView puts its hero before them)
    property bool footer: true // the battery and the panel's own buttons (the view has them in its hero)
    spacing: ControlCenter.groupGap

    GridLayout {   // one column; each section takes the row of its place in ControlCenter.shownSections
        Layout.fillWidth: true
        columns: 1
        rowSpacing: ControlCenter.groupGap

        // each section arrives in turn, in its place's order (the last few share one)
        PanelPart { shown: body.shown; order: body.orderBase + Math.min(ControlCenter.row("connections"), 3); Layout.row: ControlCenter.row("connections"); visible: ControlCenter.shows("connections") && connections.tiles.length > 0
            ControlCenterConnections { id: connections; width: parent.width; host: body.host; tiles: ControlCenter.shownTiles } }
        PanelPart { shown: body.shown; order: body.orderBase + Math.min(ControlCenter.row("screen"), 3); Layout.row: ControlCenter.row("screen"); visible: ControlCenter.shows("screen") && screen.hasAny
            ControlCenterSliders { id: screen; width: parent.width; height: Layout.preferredHeight; host: body.host; inPanel: true; title: "Screen"; parts: ["display"] } }
        PanelPart { shown: body.shown; order: body.orderBase + Math.min(ControlCenter.row("audio"), 3); Layout.row: ControlCenter.row("audio"); visible: ControlCenter.shows("audio") && audio.hasAny
            ControlCenterSliders { id: audio; width: parent.width; height: Layout.preferredHeight; host: body.host; inPanel: true; title: "Sound"; parts: ControlCenter.shownSliders } }
        PanelPart { shown: body.shown; order: body.orderBase + Math.min(ControlCenter.row("toggles"), 3); Layout.row: ControlCenter.row("toggles"); visible: ControlCenter.shows("toggles") && toggles.ids.length > 0
            ControlCenterToggles { id: toggles; width: parent.width; host: body.host; ids: ControlCenter.shownToggles; limit: 6 } }
        PanelPart { shown: body.shown; order: body.orderBase + Math.min(ControlCenter.row("media"), 3); Layout.row: ControlCenter.row("media"); visible: ControlCenter.shows("media")
            ControlCenterMedia { width: parent.width; host: body.host } }
        PanelPart { shown: body.shown; order: body.orderBase + Math.min(ControlCenter.row("power"), 3); Layout.row: ControlCenter.row("power"); visible: ControlCenter.shows("power")
            ControlCenterPower { width: parent.width; host: body.host; inPanel: true } }
    }

    Rectangle {   // hud: a rule closes the readout above the footer, like a status line
        visible: ControlCenter.hud && body.footer
        Layout.fillWidth: true
        Layout.bottomMargin: -ControlCenter.groupGap / 2
        implicitHeight: 1
        color: Theme.stroke
    }

    // ---- footer: the battery as a readout, then the panel's own buttons, quieter than the tiles ----
    PanelPart {
    visible: body.footer
    shown: body.shown; order: 5
    RowLayout {
        width: parent.width
        spacing: 2
        Row {
            visible: Sys.hasBattery
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: Theme.spaceXs
            spacing: Theme.spaceXs
            Text { anchors.verticalCenter: parent.verticalCenter; text: Sys.batteryGlyph; color: Sys.batteryLow ? Theme.error : Sys.charging ? Theme.success : Theme.subtext
                   font { family: Theme.iconFont; pixelSize: Theme.glyph } }
            Text { anchors.verticalCenter: parent.verticalCenter; text: Sys.batteryPct + "%" + (Sys.charging ? "  ·  Charging" : ""); color: Sys.batteryLow ? Theme.error : Theme.subtext
                   font { family: ControlCenter.textFont; pixelSize: Theme.fontCaption; weight: Font.Medium; features: { "tnum": 1 } } }
        }
        Item { Layout.fillWidth: true; implicitHeight: 1 }
        Repeater {
            model: [
                { glyph: "\u{F03EB}", tip: "Arrange the Control Center", run: () => SettingsApp.show("controlcenter") },
                { glyph: "\u{F0493}", tip: "Settings", run: () => SettingsApp.show("") },
                { glyph: "\u{F033E}", tip: "Lock", run: () => Quickshell.execDetached(["loginctl", "lock-session"]) },
                { glyph: "\u{F0425}", tip: "Power", run: () => PowerMenu.show() }
            ]
            Rectangle {
                id: btn
                required property var modelData
                function run() { body.host?.hide(); modelData.run() }
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: Theme.ccWell; implicitHeight: Theme.ccWell
                radius: Theme.radiusSmall
                color: area.pressed ? Theme.fillActive : area.containsMouse || btn.activeFocus ? Theme.fillHover : "transparent"
                scale: area.pressed ? Theme.pressScale : 1
                activeFocusOnTab: true
                Keys.onSpacePressed: run()
                Keys.onReturnPressed: run()
                FocusRing {}
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
                Text { anchors.centerIn: parent; text: btn.modelData.glyph; color: btn.modelData.tip === "Power" ? Theme.error : Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
                MouseArea { id: area; Accessible.role: Accessible.Button; Accessible.name: btn.modelData.tip; Accessible.onPressAction: btn.run(); anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: containsMouse ? body.host?.hint(parent, btn.modelData.tip) : body.host?.unhint(parent)
                            onClicked: btn.run() }
            }
        }
    }
    }
}
