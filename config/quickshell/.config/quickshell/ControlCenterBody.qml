import Quickshell
import QtQuick
import QtQuick.Layouts

// The Control Center's contents: its sections in the order Settings gives them, then a footer with the battery
// and the panel's own buttons (Arrange, Settings, Lock, Power). Used by ControlCenter.qml for the panel and by
// Settings > Control Center, which edits it in place (its PanelState has an `editor`, see ControlCenterPiece).
ColumnLayout {
    id: body
    property var host: null   // the PanelState of the panel it sits in
    property bool shown: true  // the panel is open: its parts arrive in turn (the Settings preview is always shown)
    property int orderBase: 0  // the first order its sections take (ControlCenterView puts its hero before them)
    property bool footer: true // the battery and the panel's own buttons (the view has them in its hero)
    spacing: ControlCenter.groupGap

    readonly property bool editing: (host?.editor ?? null) !== null
    readonly property bool cards: ControlCenter.cards
    readonly property var rows: ControlCenter.allRows.filter(id => ControlCenter.rowShown(id, editing))
    function on(id) { return rows.includes(id) }
    function at(id) { return Math.max(0, rows.indexOf(id)) }

    GridLayout {   // one column; each section takes the row of its place, and arrives in that order (the last few share one)
        Layout.fillWidth: true
        columns: 1
        rowSpacing: ControlCenter.groupGap

        // cards: the large tiles beside the upright sliders, then the round switches
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("block"), 3); Layout.row: body.at("block")
            visible: body.on("block")
            ControlCenterBlock { id: block; width: parent.width; host: body.host }
            ControlCenterPiece { over: block; host: body.host; kind: "cc-row"; what: "block"; name: ControlCenter.info("block").label; glyph: ControlCenter.info("block").glyph; under: true }
        }
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("toggles"), 3); Layout.row: body.at("toggles")
            visible: body.cards && body.on("toggles") && rounds.ids.length > 0
            ControlCenterRounds { id: rounds; width: parent.width; host: body.host; ids: body.cards ? ControlCenter.split.toggles : [] }
            ControlCenterPiece { over: rounds; host: body.host; kind: "cc-row"; what: "toggles"; name: ControlCenter.info("toggles").label; glyph: ControlCenter.info("toggles").glyph; under: true }
        }
        // the other layouts: each section on its own
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("connections"), 3); Layout.row: body.at("connections")
            visible: body.on("connections") && connections.tiles.length > 0
            ControlCenterConnections { id: connections; width: parent.width; host: body.host; tiles: body.cards ? [] : ControlCenter.shownTiles }
            ControlCenterPiece { over: connections; host: body.host; kind: "cc-row"; what: "connections"; name: ControlCenter.info("connections").label; glyph: ControlCenter.info("connections").glyph; under: true }
        }
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("screen"), 3); Layout.row: body.at("screen")
            visible: body.on("screen") && !body.cards && screen.hasAny
            ControlCenterSliders { id: screen; width: parent.width; height: Layout.preferredHeight; enabled: !body.editing; host: body.host; inPanel: true; title: "Screen"; parts: body.cards ? [] : ["display"] }
            ControlCenterPiece { over: screen; host: body.host; kind: "cc-row"; what: "screen"; name: ControlCenter.info("screen").label; glyph: ControlCenter.info("screen").glyph }
        }
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("audio"), 3); Layout.row: body.at("audio")
            visible: body.on("audio") && !body.cards && audio.hasAny
            ControlCenterSliders { id: audio; width: parent.width; height: Layout.preferredHeight; enabled: !body.editing; host: body.host; inPanel: true; title: "Sound"; parts: body.cards ? [] : ControlCenter.shownSliders }
            ControlCenterPiece { over: audio; host: body.host; kind: "cc-row"; what: "audio"; name: ControlCenter.info("audio").label; glyph: ControlCenter.info("audio").glyph }
        }
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("toggles"), 3); Layout.row: body.at("toggles")
            visible: body.on("toggles") && !body.cards && toggles.ids.length > 0
            ControlCenterToggles { id: toggles; width: parent.width; host: body.host; ids: body.cards ? [] : ControlCenter.shownToggles; limit: body.editing ? 0 : 6 }
            ControlCenterPiece { over: toggles; host: body.host; kind: "cc-row"; what: "toggles"; name: ControlCenter.info("toggles").label; glyph: ControlCenter.info("toggles").glyph; under: true }
        }
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("media"), 3); Layout.row: body.at("media")
            visible: body.on("media")
            Item {
                id: media
                width: parent.width
                height: Sys.player ? player.implicitHeight : Theme.ccTile
                ControlCenterMedia { id: player; visible: Sys.player !== null; width: parent.width; enabled: !body.editing; host: body.host }
                Rectangle {   // the editor keeps its place while nothing plays
                    visible: Sys.player === null
                    anchors.fill: parent
                    radius: Theme.radiusLarge
                    color: Theme.fill
                    Text { anchors.centerIn: parent; text: "Media, while something plays"; color: Theme.subtext; font { family: ControlCenter.textFont; pixelSize: Theme.fontCaption } }
                }
            }
            ControlCenterPiece { over: media; host: body.host; kind: "cc-row"; what: "media"; name: "Media"; glyph: ControlCenter.info("media").glyph }
        }
        PanelPart {
            shown: body.shown; order: body.orderBase + Math.min(body.at("power"), 3); Layout.row: body.at("power")
            visible: body.on("power")
            ControlCenterPower { id: power; width: parent.width; enabled: !body.editing; host: body.host; inPanel: true }
            ControlCenterPiece { over: power; host: body.host; kind: "cc-row"; what: "power"; name: ControlCenter.info("power").label; glyph: ControlCenter.info("power").glyph }
        }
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
