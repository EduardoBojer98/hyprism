import QtQuick
import Quickshell.Widgets
import qs

// Battery (laptops): one big battery with its charge and the figure inside. Click opens Battery & Power.
DockBody {
    id: b
    readonly property color tone: Sys.batteryLow ? Theme.error : Sys.charging ? Theme.success : b.ink
    shown: Sys.hasBattery
    alert: Sys.batteryLow
    tip: Sys.batterySays
    function primary() { SettingsApp.show("power") }
    ClippingRectangle {
        id: shell
        anchors { centerIn: parent; horizontalCenterOffset: -Math.round(b.s * 0.03) }
        width: Math.round(b.s * 0.78); height: Math.round(b.s * 0.46)
        radius: dock.shape === "block" ? 0 : Math.round(height * 0.32)
        color: Qt.alpha(b.tone, 0.2)
        Rectangle {
            width: parent.width * Sys.batteryPct / 100 * b.w.kick; height: parent.height   // hover: it fills up again
            color: Qt.alpha(b.tone, 0.5)
        }
        Row {
            anchors.centerIn: parent
            DockBody.Glyph { visible: Sys.charging || !b.w.opt("percent"); anchors.verticalCenter: parent.verticalCenter; text: Sys.charging ? "\u{F140B}" : ""; color: b.ink; font.pixelSize: Math.round(b.s * 0.24) }
            DockBody.Figure { visible: b.w.opt("percent"); anchors.verticalCenter: parent.verticalCenter; text: Sys.batteryPct; color: b.ink; font.pixelSize: Math.round(b.s * (Sys.charging ? 0.28 : 0.34)) }
        }
    }
    Rectangle {
        anchors { left: shell.right; leftMargin: 1; verticalCenter: parent.verticalCenter }
        width: Math.max(2, Math.round(b.s * 0.05)); height: Math.round(b.s * 0.18); radius: width / 2
        color: Qt.alpha(b.tone, 0.5)
    }
}
