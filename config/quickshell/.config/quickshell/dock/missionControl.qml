import QtQuick
import qs

// Mission Control: a small desk of windows, the focused one in the accent; they spread apart under the pointer.
DockBody {
    id: b
    tip: "Mission Control  ·  every workspace and window"
    function primary() { MissionControl.toggle() }
    Repeater {   // [x, y, width, height] as parts of the tile
        model: [[0.15, 0.17, 0.40, 0.30], [0.61, 0.17, 0.24, 0.30], [0.15, 0.53, 0.24, 0.30], [0.45, 0.53, 0.40, 0.30]]
        Rectangle {
            required property var modelData
            required property int index
            readonly property real out: b.w.lit ? 0.05 : 0
            x: Math.round(b.s * (modelData[0] + (index % 2 ? out : -out))); y: Math.round(b.s * (modelData[1] + (index > 1 ? out : -out)))
            width: Math.round(b.s * modelData[2]); height: Math.round(b.s * modelData[3])
            radius: dock.shape === "block" ? 0 : Math.round(b.s * 0.07)
            color: index === 0 ? Theme.accent : Qt.alpha(b.ink, index === 3 ? 0.75 : 0.42)
            Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
            Behavior on y { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
        }
    }
}
