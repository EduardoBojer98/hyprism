import QtQuick
import qs

// System: how busy the processor, memory and graphics are. Medium: three rings. Large: each over its last minute.
WidgetBody {
    id: b
    readonly property var ids: ["cpu", "ram", "gpu"].filter(id => Metrics.has(id))
    readonly property var names: ({ cpu: "Processor", ram: "Memory", gpu: "Graphics" })
    readings: ["cpu", "ram", "gpu", "cpu_temp"]
    opens: "Open the system monitor"
    function go() { Widgets.close(); Sensors.toggle() }
    function more(id) {
        const temp = id === "cpu" ? Sensors.temp("cpu_temp") : id === "gpu" ? Sensors.temp("gpu_temp") : ""
        return id === "ram" ? Sensors.gb(Metrics.data.ram.used) + " of " + Sensors.gb(Metrics.data.ram.total) + " GB" : temp
    }
    Row {
        id: rings
        visible: !b.tall
        anchors { fill: parent; margins: b.pad; bottomMargin: Theme.spaceS }
        Repeater {
            model: b.tall ? [] : b.ids
            Column {
                id: one
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                width: rings.width / Math.max(1, b.ids.length)
                spacing: Theme.spaceXs
                WidgetRing {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(one.width - Theme.spaceM, rings.height - name.height - parent.spacing)
                    value: Metrics.value(one.modelData) / 100
                    tone: Sensors.fillTone(Sensors.flag(one.modelData))
                    WidgetLabel { anchors.centerIn: parent; look: "figure"; text: Math.round(Metrics.value(one.modelData)); font.pixelSize: Theme.fontHeading + 2 }
                }
                WidgetLabel { id: name; anchors.horizontalCenter: parent.horizontalCenter; look: "caption"; text: b.names[one.modelData] + " %" }
            }
        }
    }
    Column {
        id: rows
        visible: b.tall
        anchors.fill: parent
        Repeater {
            model: b.tall ? b.ids : []
            Item {
                id: row
                required property string modelData
                required property int index
                width: rows.width; height: rows.height / Math.max(1, b.ids.length)
                SystemGraph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: parent.height * 0.5; values: Metrics.history[row.modelData] ?? []; ceiling: 100; flag: Sensors.flag(row.modelData) }
                WidgetLabel { id: title; anchors { left: parent.left; top: parent.top; margins: b.pad } look: "title"; text: b.names[row.modelData] }
                WidgetLabel { anchors { left: title.left; top: title.bottom } look: "caption"; text: b.more(row.modelData) }
                WidgetLabel { anchors { right: parent.right; top: parent.top; margins: b.pad } look: "figure"; text: Math.round(Metrics.value(row.modelData)) + "%" }
            }
        }
    }
}
