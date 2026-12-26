import QtQuick
import qs

// Network speed: download rising from the middle, upload hanging from it, and the busier one in figures.
DockBody {
    id: b
    readonly property var net: Metrics.data.net
    readonly property string show: w.opt("show")
    readonly property bool up: show === "up" || show === "both" && (net?.up ?? 0) > (net?.down ?? 0)
    tip: Metrics.detail("net") || "Network speed"
    function primary() { w.beside(); Sensors.toggle(dock.screen?.name ?? "") }
    Component.onCompleted: Metrics.want(["net", "net_down", "net_up"], 2)
    Component.onDestruction: Metrics.unwant(["net", "net_down", "net_up"])
    Row {
        id: figure
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(b.s * 0.08) }
        DockBody.Glyph { anchors.verticalCenter: parent.verticalCenter; text: b.up ? "\u{F005D}" : "\u{F0045}"; color: Theme.accent; font.pixelSize: Math.round(b.s * 0.24) }
        DockBody.Figure { anchors.verticalCenter: parent.verticalCenter; text: Metrics.bytes((b.up ? b.net?.up : b.net?.down) ?? 0); color: b.ink; font.pixelSize: Math.round(b.s * 0.25) }
    }
    Column {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        SystemGraph { visible: b.show !== "up"; width: parent.width; height: Math.round(b.s * (b.show === "both" ? 0.3 : 0.52)); values: Metrics.history.net_down ?? [] }
        SystemGraph { visible: b.show !== "down"; width: parent.width; height: Math.round(b.s * (b.show === "both" ? 0.22 : 0.52)); values: Metrics.history.net_up ?? []; opacity: 0.55; rotation: b.show === "both" ? 180 : 0; transform: Scale { origin.x: b.width / 2; xScale: b.show === "both" ? -1 : 1 } }
    }
}
