import QtQuick
import qs

// Clock: a light dial, or the hours over the minutes. Click opens the calendar.
DockBody {
    id: b
    readonly property date now: Sys.now
    readonly property bool digital: w.opt("face") === "digital"
    tip: Sys.time() + "  ·  " + Qt.formatDate(now, "dddd d MMMM")
    function primary() { w.beside(); Calendar.toggle() }
    Column {
        visible: b.digital
        anchors.centerIn: parent
        spacing: -Math.round(b.s * 0.16)
        scale: 1 - 0.1 * Math.sin(Math.PI * b.w.kick)
        DockBody.Figure { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.hours(); color: b.ink; font.pixelSize: Math.round(b.s * 0.46) }
        DockBody.Figure { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.minutes(); color: Theme.accent; font.pixelSize: Math.round(b.s * 0.46) }
    }
    Dial {
        visible: !b.digital
        anchors.centerIn: parent
        width: Math.round(b.s * 0.84)
        face: b.ink; ink: b.paper
        hours: b.now.getHours(); minutes: b.now.getMinutes()
        creep: b.w.opt("seconds") ? b.now.getSeconds() / 60 : 0
        spin: b.w.kick   // hover: the hands sweep once round
    }
}
