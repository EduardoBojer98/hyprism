import QtQuick

// The island's media player: what Sys.player (MPRIS) is playing, with real controls. The cover is not drawn
// here: Island.qml flies one shared cover from the collapsed pill into `artSlot`, so it is the same object.
Item {
    id: v
    property bool shown: false
    readonly property var p: Sys.player
    readonly property Item artSlot: art
    readonly property int pad: Theme.islandPad

    implicitWidth: 440
    implicitHeight: pad * 2 + art.height

    // MPRIS doesn't push the position: ask for it once a second, only while it is on screen and playing
    Timer {
        running: v.shown && (v.p?.isPlaying ?? false) && (v.p?.positionSupported ?? false)
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: v.p.positionChanged()
    }
    function clock(s) {
        s = Math.max(0, Math.floor(s))
        const m = Math.floor(s / 60), h = Math.floor(m / 60)
        return (h ? h + ":" + String(m % 60).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0")
    }

    Item { id: art; x: v.pad; y: v.pad; width: 140; height: 140 }
    // where the clock chip waits while the player is open (Island.qml): top right
    Item { id: chip; x: v.width - v.pad - width; y: v.pad - 4; width: 52; height: 24 }
    readonly property Item timeChip: chip

    readonly property real col: art.x + art.width + 20
    readonly property real colW: width - col - v.pad

    IslandPart {
        shown: v.shown; order: 0
        x: v.col; y: v.pad + 2; width: v.colW - 60; height: 16
        Text {
            width: parent.width
            text: (v.p?.identity || "Media").toUpperCase()
            color: Theme.islandFaint
            elide: Text.ElideRight
            font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.9 }
        }
    }
    IslandPart {
        shown: v.shown; order: 1
        x: v.col; y: v.pad + 22; width: v.colW; height: 48
        Text {
            id: title
            width: parent.width
            text: v.p?.trackTitle || "Nothing playing"
            color: Theme.islandInk
            elide: Text.ElideRight
            font { family: Theme.displayFont; pixelSize: 18; weight: Font.DemiBold; letterSpacing: -0.2 }
        }
        Text {
            anchors { top: title.bottom; topMargin: 3 }
            width: parent.width
            text: v.p?.trackArtist || v.p?.trackAlbum || ""
            color: Theme.islandDim
            elide: Text.ElideRight
            font { family: Theme.font; pixelSize: 14 }
        }
    }
    // progress: click or drag to seek where the player allows it
    IslandPart {
        id: prog
        shown: v.shown; order: 2
        x: v.col; y: v.pad + 80; width: v.colW; height: 26
        visible: opacity > 0 && (v.p?.lengthSupported ?? false) && (v.p?.length ?? 0) > 0
        readonly property real frac: Math.max(0, Math.min(1, (v.p?.position ?? 0) / Math.max(1, v.p?.length ?? 1)))
        Rectangle {
            id: track
            width: parent.width; height: seek.containsMouse || seek.pressed ? 6 : 4; radius: height / 2
            y: 4 - height / 2 + 2
            color: Theme.islandFill
            Behavior on height { NumberAnimation { duration: Theme.animFast } }
            Rectangle { width: Math.max(height, parent.width * prog.frac); height: parent.height; radius: parent.radius; color: Theme.islandInk }
        }
        Text {
            anchors { left: parent.left; bottom: parent.bottom }
            text: v.clock(v.p?.position ?? 0)
            color: Theme.islandFaint
            font { family: Theme.font; pixelSize: 11; features: { "tnum": 1 } }
        }
        Text {
            anchors { right: parent.right; bottom: parent.bottom }
            text: "−" + v.clock((v.p?.length ?? 0) - (v.p?.position ?? 0))
            color: Theme.islandFaint
            font { family: Theme.font; pixelSize: 11; features: { "tnum": 1 } }
        }
        MouseArea {
            id: seek
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 14
            hoverEnabled: true
            enabled: v.p?.canSeek ?? false
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            function go(x) { v.p.position = Math.max(0, Math.min(1, x / width)) * v.p.length }
            onPressed: e => go(e.x)
            onPositionChanged: e => { if (pressed) go(e.x) }
        }
    }
    IslandPart {
        shown: v.shown; order: 3
        x: v.col; y: art.y + art.height - 44; width: v.colW; height: 44
        Row {
            anchors.centerIn: parent
            spacing: 18
            IslandButton {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{F04AE}"; label: "Previous"
                enabled: v.p?.canGoPrevious ?? false
                onClicked: v.p.previous()
            }
            IslandButton {
                size: 44; glyphSize: 24; filled: true
                glyph: v.p?.isPlaying ? "\u{F03E4}" : "\u{F040A}"
                label: v.p?.isPlaying ? "Pause" : "Play"
                enabled: v.p?.canTogglePlaying ?? false
                onClicked: v.p.togglePlaying()
            }
            IslandButton {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{F04AD}"; label: "Next"
                enabled: v.p?.canGoNext ?? false
                onClicked: v.p.next()
            }
        }
    }
}
