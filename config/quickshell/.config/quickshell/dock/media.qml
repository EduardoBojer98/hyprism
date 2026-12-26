import QtQuick
import qs

// Media: the cover, edge to edge, and how far the track is along the foot. Click pauses, right-click and scroll skip.
DockBody {
    id: b
    readonly property var p: Sys.player
    readonly property bool playing: p?.isPlaying ?? false
    shown: p !== null && Sys.track !== ""
    tip: (playing ? "Playing: " : "Paused: ") + Sys.track + "  ·  scroll to skip"
    function primary() { p?.togglePlaying() }
    function secondary() { p?.next() }
    function scrolled(delta) { if (delta > 0) p?.previous(); else p?.next() }
    // MPRIS only reports the position when asked: once a second while it plays
    Timer { running: b.playing && (b.p?.positionSupported ?? false); interval: 1000; repeat: true; onTriggered: b.p.positionChanged() }
    Image {
        id: cover
        anchors.fill: parent
        source: b.p?.trackArtUrl ?? ""
        fillMode: Image.PreserveAspectCrop
        sourceSize { width: b.s * 2; height: b.s * 2 }
        asynchronous: true
        scale: b.w.lit ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    }
    DockBody.Glyph {
        visible: cover.status !== Image.Ready && !veil.shown
        anchors.centerIn: parent
        text: "\u{F075A}"; color: Theme.accent
        font.pixelSize: Math.round(b.s * 0.5)
    }
    Rectangle {   // paused, or under the pointer: what a click does
        id: veil
        readonly property bool shown: !b.playing || b.w.lit
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)
        opacity: shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
        DockBody.Glyph { anchors.centerIn: parent; text: b.playing ? "\u{F03E4}" : "\u{F040A}"; color: Theme.onImage; font.pixelSize: Math.round(b.s * 0.5) }
    }
    Rectangle {
        visible: (b.p?.lengthSupported ?? false) && b.p.length > 0
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.max(3, Math.round(b.s * 0.07))
        color: Qt.rgba(0, 0, 0, 0.55)
        Rectangle { width: parent.width * Math.min(1, (b.p?.position ?? 0) / Math.max(1, b.p?.length ?? 1)); height: parent.height; color: Theme.accent }
    }
}
