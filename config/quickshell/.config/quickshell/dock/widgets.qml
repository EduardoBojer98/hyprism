import QtQuick
import qs

// Widgets: the panel at the screen's side, in small. Click opens it.
DockBody {
    id: b
    tip: "Widgets"
    function primary() { Widgets.toggle(dock.screen?.name ?? "") }
    Repeater {   // [x, y, width, round, tone]
        model: [[0.17, 0.17, 0.29, true, b.ink], [0.54, 0.17, 0.29, false, Qt.alpha(b.ink, 0.45)], [0.17, 0.54, 0.66, false, Theme.accent]]
        Rectangle {
            required property var modelData
            required property int index
            x: Math.round(b.s * modelData[0]); y: Math.round(b.s * modelData[1])
            width: Math.round(b.s * modelData[2]); height: Math.round(b.s * 0.29)
            radius: dock.shape === "block" ? 0 : modelData[3] ? height / 2 : Math.round(b.s * 0.08)
            color: modelData[4]
            scale: 1 - 0.16 * Math.sin(Math.PI * Math.max(0, Math.min(1, b.w.kick * 1.6 - index * 0.3)))   // hover: they give in turn
        }
    }
}
