import QtQuick
import Quickshell
import qs

// Trash: a can whose lid lifts under the pointer; paper shows when there is something in it.
DockFolder {
    id: b
    // right-click once to arm, again to empty: nothing is lost by a stray click
    property bool armed: false
    readonly property int count: Number(lines[0]) || 0
    readonly property color tone: armed ? Theme.error : ink
    alert: armed
    badge: count > 0 ? (count > 99 ? "99+" : String(count)) : ""
    badgeTone: armed ? Theme.error : ink
    script: 'ls -A "${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files" 2>/dev/null | wc -l'
    tip: armed ? "Right-click again to empty the trash" : count === 0 ? "Trash: empty" : "Trash: " + count + (count === 1 ? " item" : " items") + "  ·  right-click to empty"
    function primary() { armed = false; Quickshell.execDetached(["xdg-open", "trash:///"]) }
    function secondary() {
        if (count === 0) return
        if (!armed) { armed = true; disarm.restart(); return }
        armed = false
        Quickshell.execDetached(["gio", "trash", "--empty"])
        refreshSoon.restart()
    }
    Timer { id: disarm; interval: 4000; onTriggered: b.armed = false }
    Timer { id: refreshSoon; interval: 800; onTriggered: b.refresh() }
    Item {
        anchors { centerIn: parent; verticalCenterOffset: Math.round(b.s * 0.02) }
        width: Math.round(b.s * 0.5); height: Math.round(b.s * 0.6)
        Repeater {   // crumpled paper over the rim
            model: b.count > 0 ? [[0.16, 0.14, -12], [0.46, 0.09, 16]] : []
            Rectangle {
                required property var modelData
                x: parent.width * modelData[0]; y: parent.height * modelData[1]
                width: parent.width * 0.38; height: width; radius: width * 0.25
                rotation: modelData[2]
                color: Theme.accent
                antialiasing: true
            }
        }
        Item {   // the lid, hinged at the right
            width: parent.width; height: Math.round(parent.height * 0.17)
            y: b.count > 0 ? -height * 0.35 : 0
            transformOrigin: Item.BottomRight
            rotation: b.w.lit || b.armed ? 24 : b.count > 0 ? 9 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
            Rectangle { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                        width: parent.width * 0.36; height: parent.height; radius: height * 0.35; color: b.tone; antialiasing: true }
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: Math.max(2, parent.height * 0.55); radius: height / 2; color: b.tone; antialiasing: true }
        }
        Rectangle {   // the can
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: Math.round(parent.width * 0.82); height: Math.round(parent.height * 0.76)
            radius: Math.round(width * 0.16); topLeftRadius: 1; topRightRadius: 1
            color: b.tone
            Row {
                anchors.centerIn: parent
                spacing: Math.round(b.s * 0.055)
                Repeater { model: 3; Rectangle { width: Math.max(1.5, b.s * 0.035); height: Math.round(b.s * 0.26); radius: width / 2; color: Qt.alpha(b.paper, 0.6) } }
            }
        }
    }
}
