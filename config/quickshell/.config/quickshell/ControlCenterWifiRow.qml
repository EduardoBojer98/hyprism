import Quickshell.Networking
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Control Center building block (used by ControlCenter.qml and its parts).
// A Wi-Fi network row; a secured network you haven't joined asks for its password right under it
ColumnLayout {
    id: wr
    property var host: null   // the panel it sits in (PanelState): ControlCenter.view or a Flyout's
    required property var modelData
    readonly property bool secured: modelData.security !== WifiSecurityType.Open
    readonly property bool failed: wr.host ? wr.host.wifiFailed === modelData.name : false   // not ?.: V4 can still give undefined here
    Layout.fillWidth: true
    spacing: 2

    ControlCenterDeviceRow {
        glyph: wr.modelData.signalStrength > 0.66 ? "\u{F0928}" : wr.modelData.signalStrength > 0.33 ? "\u{F0925}" : "\u{F091F}"
        title: wr.modelData.name
        subtitle: wr.modelData.stateChanging ? (wr.modelData.connected ? "Disconnecting…" : "Connecting…")
                : wr.modelData.connected ? "Connected"
                : wr.failed ? "Couldn't connect" + (wr.secured ? ". Check the password." : "")
                : wr.modelData.known ? "Saved" : wr.secured ? "Secured" : "Open"
        warn: wr.failed && !wr.modelData.connected
        trailingGlyph: wr.secured ? "\u{F033E}" : ""
        selected: wr.modelData.connected
        action: wr.modelData.connected ? "Disconnect" : "Join"
        onClicked: {
            wr.host.wifiFailed = ""
            if (wr.modelData.connected) wr.modelData.disconnect()
            else if (wr.modelData.known || !wr.secured) wr.modelData.connect()
            else wr.host.passwordFor = wr.modelData
        }
    }
    Connections {
        target: wr.modelData
        function onConnectionFailed() { wr.host.wifiFailed = wr.modelData.name; if (wr.secured) wr.host.passwordFor = wr.modelData }
    }
    RowLayout {   // password, under the network it's for
        visible: wr.host ? wr.host.passwordFor === wr.modelData : false
        onVisibleChanged: if (!visible) reveal.active = false   // dots again next time
        Layout.fillWidth: true
        Layout.leftMargin: 44
        Layout.rightMargin: 6
        Layout.bottomMargin: 6
        spacing: 6
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: Theme.radiusSmall
            color: Theme.fill
            border { color: psk.activeFocus ? Theme.accent : Theme.stroke; width: 1 }
            TextInput {
                id: psk
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                echoMode: reveal.active ? TextInput.Normal : TextInput.Password
                color: Theme.text
                font { family: ControlCenter.textFont; pixelSize: Theme.fontSize }
                focus: parent.parent.visible
                onAccepted: join()
                Keys.onEscapePressed: wr.host.passwordFor = null
                function join() { if (!text) return; wr.host.wifiFailed = ""; wr.modelData.connectWithPsk(text); text = ""; wr.host.passwordFor = null }
                Text { visible: !psk.text; anchors.verticalCenter: parent.verticalCenter; text: "Password"; color: Theme.muted; font: psk.font }
            }
        }
        Chip { id: reveal; label: active ? "Hide" : "Show"; onClicked: active = !active }
        Chip { label: "Join"; active: psk.text !== ""; onClicked: psk.join() }
    }
}
