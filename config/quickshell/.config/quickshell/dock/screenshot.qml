import QtQuick
import Quickshell
import qs

// Screenshot: a viewfinder. Click captures an area, right-click has the other screen tools.
DockBody {
    id: b
    tip: "Screenshot an area  ·  right-click for more tools"
    function primary() { Quickshell.execDetached(["sh", "-c", "sleep 0.3; screenshot"]) }
    function secondary() { w.beside(); UtilityMenu.toggle() }
    Item {
        id: finder
        anchors.centerIn: parent
        width: Math.round(b.s * 0.62); height: width
        scale: 1 - 0.22 * Math.sin(Math.PI * b.w.kick)   // hover: it closes in on the picture
        Repeater {   // the four corners
            model: 4
            Item {
                required property int index
                anchors.fill: parent
                rotation: index * 90
                Rectangle { width: Math.round(parent.width * 0.32); height: Math.max(2, Math.round(b.s * 0.07)); radius: height / 2; color: b.ink }
                Rectangle { width: Math.max(2, Math.round(b.s * 0.07)); height: Math.round(parent.width * 0.32); radius: width / 2; color: b.ink }
            }
        }
        Rectangle { anchors.centerIn: parent; width: Math.round(b.s * 0.24); height: width; radius: width / 2; color: Theme.accent }
    }
}
