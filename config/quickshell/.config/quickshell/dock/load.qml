import QtQuick
import qs

// System load: the last minute as a graph across the tile, the figure over it. Click opens the system monitor.
DockBody {
    id: b
    readonly property string metric: w.opt("measure")   // cpu, ram or gpu (Metrics ids)
    property string wanted: ""                          // the reading asked for, given back on a switch
    readonly property real pct: Math.max(0, Metrics.value(metric))
    tip: Metrics.detail(metric) || Metrics.registry[metric]?.name || "Load"
    function primary() { w.beside(); Sensors.toggle(dock.screen?.name ?? "") }
    function ask() { if (wanted) Metrics.unwant([wanted]); wanted = metric; Metrics.want([metric], 2) }
    onMetricChanged: ask()
    Component.onCompleted: if (!wanted) ask()
    Component.onDestruction: if (wanted) Metrics.unwant([wanted])
    SystemGraph {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.round(b.s * 0.52)
        values: Metrics.history[b.metric] ?? []
        ceiling: 100
        flag: Sensors.flag(b.metric)
    }
    DockBody.Figure {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(b.s * 0.06) }
        text: Math.round(b.pct) + "%"
        color: b.ink
        font.pixelSize: Math.round(b.s * 0.34)
    }
}
