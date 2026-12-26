import QtQuick
import Quickshell
import qs

// Downloads: the newest file as a page with its type on it, older ones of today fanned out behind. Click opens the folder.
DockFolder {
    id: b
    readonly property string dir: lines[0] ?? ""
    readonly property int count: Number(lines[1]) || 0
    readonly property string newest: lines[2] ?? ""
    readonly property string type: { const m = /\.([A-Za-z0-9]{1,4})$/.exec(newest); return m ? m[1].toUpperCase() : "" }
    badge: count > 0 ? (count > 99 ? "99+" : String(count)) : ""
    script: 'd=$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Downloads"); echo "$d"; find "$d" -maxdepth 1 -type f -mtime -1 ! -name ".*" 2>/dev/null | wc -l; ls -tp "$d" 2>/dev/null | grep -v / | head -1'
    tip: newest !== "" ? "Downloads: " + newest + (count > 1 ? " and " + (count - 1) + " more today" : "") : "Downloads"
    function primary() { if (dir !== "") Quickshell.execDetached(["xdg-open", dir]) }
    Item {
        anchors { centerIn: parent; verticalCenterOffset: Math.round(b.s * 0.02) }
        width: Math.round(b.s * 0.5); height: Math.round(b.s * 0.64)
        Repeater {
            model: [{ angle: -14, alpha: 0.3, from: 3 }, { angle: 12, alpha: 0.5, from: 2 }]
            Rectangle {
                required property var modelData
                anchors.fill: parent
                radius: Math.round(b.s * 0.08)
                color: Qt.alpha(b.ink, modelData.alpha)
                visible: b.count >= modelData.from
                transformOrigin: Item.Bottom
                rotation: modelData.angle * (b.w.lit ? 1.6 : 1)   // hover: the pages fan out
                Behavior on rotation { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
                antialiasing: true
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: Math.round(b.s * 0.08)
            color: b.ink
            DockBody.Glyph {   // hover: the arrow drops in
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(b.s * (b.type ? 0.03 : 0.12)) }
                text: "\u{F01DA}"
                color: Qt.tint(b.ink, Qt.alpha(b.paper, 0.75))
                transform: Translate { y: (b.w.kick - 1) * b.s * 0.12 }
                font.pixelSize: Math.round(b.s * 0.34)
            }
            Rectangle {
                visible: b.type !== ""
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: Math.round(b.s * 0.24)
                bottomLeftRadius: parent.radius; bottomRightRadius: parent.radius
                color: Theme.accent
                Text { anchors.centerIn: parent; text: b.type; color: Theme.accentText; font { family: Theme.font; pixelSize: Math.round(b.s * (b.type.length > 3 ? 0.17 : 0.2)); weight: Font.Bold } }
            }
        }
    }
}
