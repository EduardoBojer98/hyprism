import QtQuick
import qs

// Volume: the tile fills up to the level. Click mutes, scroll changes it, right-click opens Sound.
DockBody {
    id: b
    shown: Sys.sink !== null
    tip: Sys.muted ? "Volume: muted" : "Volume: " + Math.round(Sys.volume * 100) + "%  ·  scroll to change"
    function primary() { Sys.toggleMute() }
    function secondary() { SettingsApp.show("sound") }
    function scrolled(delta) { Sys.nudgeVolume(delta > 0 ? 1 : -1) }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Sys.muted ? 0 : parent.height * Math.min(1, Sys.volume)
        color: Qt.alpha(b.ink, 0.24)
        Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
        Rectangle { width: parent.width; height: Math.min(parent.height, Math.max(2, Math.round(b.s * 0.045))); color: b.ink }   // the level itself
    }
    DockBody.Glyph {
        anchors.centerIn: parent
        text: Sys.volumeGlyph
        color: Sys.muted ? Qt.alpha(b.ink, 0.5) : b.ink
        font.pixelSize: Math.round(b.s * 0.5)
        scale: 1 + 0.15 * Math.sin(Math.PI * b.w.kick)   // hover: one beat
    }
}
