import QtQuick
import qs

// Network: what you are connected to, and the download and upload of the last minute.
WidgetBody {
    id: b
    readonly property var net: Metrics.data.net
    readings: ["net", "net_down", "net_up"]
    opens: "Open network settings"
    function go() { Widgets.close(); SettingsApp.show("network") }
    SystemGraph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Math.round(b.height * (b.wide ? 0.42 : 0.24)); values: Metrics.history.net_down ?? [] }
    SystemGraph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Math.round(b.height * (b.wide ? 0.42 : 0.24)); values: Metrics.history.net_up ?? []; opacity: 0.35; ceiling: Math.max(1, ...(Metrics.history.net_down ?? [])) }
    Row {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad; topMargin: b.pad - 2 }
        spacing: Theme.spaceS
        Text { id: icon; anchors.verticalCenter: parent.verticalCenter; text: Sys.networkGlyph; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
        WidgetLabel { anchors.verticalCenter: parent.verticalCenter; width: parent.width - icon.width - parent.spacing; look: "title"; text: Sys.networkName }
    }
    Grid {
        anchors { left: head.left; right: head.right; top: head.bottom; topMargin: Theme.spaceS }
        columns: b.wide ? 2 : 1
        columnSpacing: Theme.spaceXl; rowSpacing: 2
        Repeater {
            model: [{ glyph: "\u{F0045}", name: "Download", key: "down" }, { glyph: "\u{F005D}", name: "Upload", key: "up" }]
            Row {
                id: flow
                required property var modelData
                spacing: Theme.spaceXs
                Text { anchors.verticalCenter: parent.verticalCenter; text: flow.modelData.glyph; color: flow.modelData.key === "down" ? Theme.accent : Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
                WidgetLabel { anchors.verticalCenter: parent.verticalCenter; text: Sensors.rate(b.net?.[flow.modelData.key] ?? 0); font.weight: Font.DemiBold; Accessible.name: flow.modelData.name + " " + text }
            }
        }
    }
}
