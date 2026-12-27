import QtQuick
import qs

// Network: what you are connected to, and the traffic of the last minute: download up from the middle, upload down from it.
WidgetBody {
    id: b
    readonly property var net: Metrics.data.net
    readonly property color upTone: Theme.hue(290)
    readings: ["net", "net_down", "net_up"]
    opens: "Open network settings"
    function go() { Widgets.close(); SettingsApp.show("network") }
    WidgetHead { id: head; visible: b.rows > 1; anchors { left: parent.left; right: parent.right; top: parent.top; margins: b.pad } glyph: Sys.networkGlyph; title: Sys.networkName; tone: b.tone }
    Grid {
        id: flows
        anchors { left: parent.left; leftMargin: b.pad }
        y: b.rows === 1 ? (b.height - height) / 2 : head.y + head.height + Theme.spaceS
        columns: b.wide ? 2 : 1
        columnSpacing: Theme.spaceXl; rowSpacing: Theme.spaceXs
        Repeater {
            model: [{ glyph: "\u{F0045}", name: "Download", key: "down", tone: b.tone }, { glyph: "\u{F005D}", name: "Upload", key: "up", tone: b.upTone }]
            Row {
                id: flow
                required property var modelData
                spacing: Theme.spaceS
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.spaceXl; height: width; radius: Theme.radius === 0 ? 0 : width / 2; color: Qt.alpha(flow.modelData.tone, 0.24)
                    Text { anchors.centerIn: parent; text: flow.modelData.glyph; color: flow.modelData.tone; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
                }
                WidgetLabel { anchors.verticalCenter: parent.verticalCenter; text: Sensors.rate(b.net?.[flow.modelData.key] ?? 0); font { pixelSize: b.wide ? Theme.fontHeading : Theme.fontTitle; weight: Font.Bold } Accessible.name: flow.modelData.name + " " + text }
            }
        }
    }
    Item {
        id: graphs
        visible: b.rows > 1
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: b.height - flows.y - flows.height - Theme.spaceS
        SystemGraph { width: parent.width; height: parent.height * 0.62; values: Metrics.history.net_down ?? []; tone: b.tone }
        SystemGraph { y: parent.height * 0.62; width: parent.width; height: parent.height * 0.38; values: Metrics.history.net_up ?? []; tone: b.upTone; transform: Scale { origin.y: graphs.height * 0.19; yScale: -1 } }
    }
}
