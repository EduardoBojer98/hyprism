import QtQuick
import qs

// System: how busy the processor, memory and graphics are. One cell: the processor. Square: rings inside each other. Wide:
// the rings with their figures. Large: each over its last minute; taller: the busiest apps as well.
WidgetBody {
    id: b
    readonly property var ids: ["cpu", "ram", "gpu"].filter(id => Metrics.has(id))
    readonly property var names: ({ cpu: "Processor", ram: "Memory", gpu: "Graphics" })
    readonly property var tones: ({ cpu: Theme.hue(160), ram: Theme.hue(205), gpu: Theme.hue(285) })
    readings: ["cpu", "ram", "gpu", "cpu_temp"]
    opens: "Open the system monitor"
    function go() { Widgets.close(); Sensors.toggle() }
    function toneOf(id) { const f = Sensors.flag(id); return f ? Sensors.fillTone(f) : tones[id] }   // busy: the warning's own colour
    function more(id) {
        const temp = id === "cpu" ? Sensors.temp("cpu_temp") : id === "gpu" ? Sensors.temp("gpu_temp") : ""
        return id === "ram" ? Sensors.gb(Metrics.data.ram.used) + " of " + Sensors.gb(Metrics.data.ram.total) + " GB" : temp
    }
    readonly property bool lists: rows > 4
    property bool reading: false
    function read(on) { if (on !== reading) { reading = on; Sensors.appReaders += on ? 1 : -1 } }
    readonly property bool wants: live && lists
    onWantsChanged: read(wants)
    Component.onDestruction: read(false)

    WidgetRing {
        visible: b.tiny
        anchors.centerIn: parent
        width: b.width - b.pad * 2
        value: Metrics.value("cpu") / 100 * b.wake
        tone: b.toneOf("cpu")
        Column {
            anchors.centerIn: parent
            WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; look: "title"; text: Math.max(0, Math.round(Metrics.value("cpu"))) + "%"; font.weight: Font.Bold }
            WidgetLabel { anchors.horizontalCenter: parent.horizontalCenter; look: "caption"; text: "CPU"; topPadding: -Theme.spaceXs }
        }
    }
    Item {
        id: rings
        visible: !b.tiny && !b.tall
        x: b.pad; y: b.pad
        width: b.height - b.pad * 2; height: width
        Repeater {
            model: rings.visible ? b.ids : []
            WidgetRing {
                required property string modelData
                required property int index
                thick: Math.round(rings.width * 0.105)
                anchors.centerIn: parent
                width: rings.width - index * (thick * 2 + Theme.spaceS)
                value: Metrics.value(modelData) / 100 * b.wake
                tone: b.toneOf(modelData)
            }
        }
        WidgetLabel { visible: !b.wide; anchors.centerIn: parent; look: "title"; text: Math.max(0, Math.round(Metrics.value("cpu"))) + "%"; font.weight: Font.Bold }
    }
    Column {
        visible: b.wide && !b.tall
        anchors { left: rings.right; leftMargin: b.pad + Theme.spaceXs; right: parent.right; rightMargin: b.pad; verticalCenter: parent.verticalCenter }
        spacing: Theme.spaceM
        Repeater {
            model: b.wide && !b.tall ? b.ids : []
            Item {
                id: line
                required property string modelData
                width: parent.width; height: words.height
                Rectangle { id: dot; width: 5; height: parent.height - 4; y: 2; radius: 2.5; color: b.toneOf(line.modelData) }
                Column {
                    id: words
                    anchors { left: dot.right; leftMargin: Theme.spaceS + 2 }
                    WidgetLabel { text: b.names[line.modelData]; font.weight: Font.Medium }
                    WidgetLabel { look: "caption"; text: b.more(line.modelData) || " " }
                }
                WidgetLabel { anchors { right: parent.right; verticalCenter: parent.verticalCenter } look: "figure"; text: Math.round(Metrics.value(line.modelData)) + "%"; font { pixelSize: Theme.fontDisplay; weight: Font.Bold } }
            }
        }
    }
    Column {
        id: rows_
        visible: b.tall
        width: parent.width
        height: b.lists ? b.height * 0.66 : b.height
        Repeater {
            model: b.tall ? b.ids : []
            Item {
                id: row
                required property string modelData
                width: rows_.width; height: rows_.height / Math.max(1, b.ids.length)
                SystemGraph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: parent.height * 0.52; values: Metrics.history[row.modelData] ?? []; ceiling: 100; flag: Sensors.flag(row.modelData); tone: b.toneOf(row.modelData) }
                WidgetLabel { id: title; anchors { left: parent.left; top: parent.top; leftMargin: b.pad; topMargin: b.pad - 2 } look: "title"; text: b.names[row.modelData] }
                WidgetLabel { anchors { left: title.left; top: title.bottom } look: "caption"; text: b.more(row.modelData) }
                WidgetLabel { anchors { right: parent.right; top: parent.top; rightMargin: b.pad; topMargin: b.pad - 6 } look: "figure"; text: Math.round(Metrics.value(row.modelData)) + "%"; font { pixelSize: Theme.fontDisplay + 6; weight: Font.Bold } }
            }
        }
    }
    Column {
        visible: b.lists
        anchors { left: parent.left; right: parent.right; top: rows_.bottom; margins: b.pad }
        spacing: Theme.spaceS
        WidgetLabel { look: "title"; text: "Busiest apps" }
        SystemApps { width: parent.width; apps: Sensors.apps.cpu; rows: 4; spacing: Theme.spaceS }
    }
}
