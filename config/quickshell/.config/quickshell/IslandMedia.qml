import QtQuick

// The island's media player: what Sys.player (MPRIS) is playing, with real controls and the output volume.
// The cover is not drawn here: Island.qml flies one shared cover from the collapsed pill into `artSlot`, and the
// time into `timeChip`, so they stay the same objects across states.
//
//   [ cover ]  SOURCE                      12:04
//   [       ]  Title
//   [       ]  Artist
//   [       ]  2:22 ━━━━━━━━━━━━──────── −7:37
//   [       ]  ⏮  ( ▶ )  ⏭           🔈 ━━━──
Item {
    id: v
    property bool shown: false
    readonly property var p: Sys.player
    readonly property Item artSlot: art
    readonly property Item timeChip: chip
    readonly property int pad: Theme.islandPad

    implicitWidth: 408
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

    Item { id: art; x: v.pad; y: v.pad; width: 120; height: 120 }
    Item { id: chip; x: v.width - v.pad - width + 2; y: v.pad - 3; width: 44; height: 20 }

    readonly property real col: art.x + art.width + 18
    readonly property real colW: width - col - v.pad

    IslandPart {
        shown: v.shown; order: 0
        x: v.col; y: v.pad + 1; width: v.colW - chip.width - 8; height: 14
        Row {
            spacing: 6
            Rectangle {   // lit in the accent while playing
                anchors.verticalCenter: parent.verticalCenter
                width: 5; height: 5; radius: 2.5
                color: (v.p?.isPlaying ?? false) ? Theme.islandAccent : Theme.islandFaint
            }
            Text {
                text: (v.p?.identity || "Media").toUpperCase()
                color: Theme.islandFaint
                width: Math.min(implicitWidth, v.colW - chip.width - 24)
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Theme.islandMicro; weight: Font.DemiBold; letterSpacing: 1.1 }
            }
        }
    }
    IslandPart {
        shown: v.shown; order: 1
        x: v.col; y: v.pad + 20; width: v.colW; height: 42
        Text {
            id: title
            width: parent.width
            text: v.p?.trackTitle || "Nothing playing"
            color: Theme.islandInk
            elide: Text.ElideRight
            font { family: Theme.displayFont; pixelSize: Theme.islandTitle; weight: Font.DemiBold; letterSpacing: -0.15 }
        }
        Text {
            anchors { top: title.bottom; topMargin: 2 }
            width: parent.width
            text: v.p?.trackArtist || v.p?.trackAlbum || ""
            color: Theme.islandDim
            elide: Text.ElideRight
            font { family: Theme.font; pixelSize: Theme.islandBody }
        }
    }
    // progress, times either side: click or drag to seek where the player allows it
    IslandPart {
        id: prog
        shown: v.shown; order: 2
        x: v.col; y: v.pad + 70; width: v.colW; height: 16
        visible: opacity > 0 && (v.p?.lengthSupported ?? false) && (v.p?.length ?? 0) > 0
        readonly property real frac: Math.max(0, Math.min(1, (v.p?.position ?? 0) / Math.max(1, v.p?.length ?? 1)))
        Text {
            id: posText
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            text: v.clock(v.p?.position ?? 0)
            color: Theme.islandDim
            font { family: Theme.font; pixelSize: Theme.islandSmall; features: { "tnum": 1 } }
        }
        Text {
            id: leftText
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 38
            horizontalAlignment: Text.AlignRight
            text: "−" + v.clock((v.p?.length ?? 0) - (v.p?.position ?? 0))
            color: Theme.islandFaint
            font { family: Theme.font; pixelSize: Theme.islandSmall; features: { "tnum": 1 } }
        }
        Item {
            anchors { left: posText.right; right: leftText.left; leftMargin: 4; rightMargin: 4; verticalCenter: parent.verticalCenter }
            height: 16
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: seek.containsMouse || seek.pressed ? 6 : 4; radius: height / 2
                color: Theme.islandFill
                Behavior on height { NumberAnimation { duration: Theme.animFast } }
                Rectangle { width: Math.max(height, parent.width * prog.frac); height: parent.height; radius: parent.radius; color: Theme.islandInk }
            }
            MouseArea {
                id: seek
                anchors.fill: parent
                hoverEnabled: true
                enabled: v.p?.canSeek ?? false
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                function go(x) { v.p.position = Math.max(0, Math.min(1, x / width)) * v.p.length }
                onPressed: e => go(e.x)
                onPositionChanged: e => { if (pressed) go(e.x) }
            }
        }
    }
    // transport at the left, the output volume at the right, both on the cover's lower edge
    IslandPart {
        shown: v.shown; order: 3
        x: v.col - 6; y: art.y + art.height - 38; width: v.colW + 6; height: 38
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            IslandButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 32; glyphSize: 20
                glyph: "\u{F04AE}"; label: "Previous"
                enabled: v.p?.canGoPrevious ?? false
                onClicked: v.p.previous()
            }
            IslandButton {
                size: 38; glyphSize: 22; filled: true
                glyph: v.p?.isPlaying ? "\u{F03E4}" : "\u{F040A}"
                label: v.p?.isPlaying ? "Pause" : "Play"
                enabled: v.p?.canTogglePlaying ?? false
                onClicked: v.p.togglePlaying()
            }
            IslandButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 32; glyphSize: 20
                glyph: "\u{F04AD}"; label: "Next"
                enabled: v.p?.canGoNext ?? false
                onClicked: v.p.next()
            }
        }
        // output volume (the default sink, the same one the Control Center sets)
        Item {
            visible: Sys.sink !== null
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 96; height: 28
            Text {
                id: volGlyph
                anchors.verticalCenter: parent.verticalCenter
                text: Sys.volumeGlyph
                color: Theme.islandDim
                font { family: Theme.iconFont; pixelSize: Theme.glyphS }
                MouseArea { anchors { fill: parent; margins: -4 } cursorShape: Qt.PointingHandCursor; onClicked: Sys.toggleMute() }
            }
            Item {
                anchors { left: volGlyph.right; leftMargin: 8; right: parent.right; verticalCenter: parent.verticalCenter }
                height: 20
                Accessible.role: Accessible.Slider
                Accessible.name: "Volume"
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: vol.containsMouse || vol.pressed ? 6 : 4; radius: height / 2
                    color: Theme.islandFill
                    Behavior on height { NumberAnimation { duration: Theme.animFast } }
                    Rectangle { width: Math.max(height, parent.width * Math.min(1, Sys.volume)); height: parent.height; radius: parent.radius; color: Sys.muted ? Theme.islandFaint : Theme.islandDim }
                }
                MouseArea {
                    id: vol
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    function go(x) { const a = Sys.sink?.audio; if (a) a.volume = Math.max(0, Math.min(1, x / width)) }
                    onPressed: e => go(e.x)
                    onPositionChanged: e => { if (pressed) go(e.x) }
                    onWheel: e => Sys.nudgeVolume(e.angleDelta.y > 0 ? 1 : -1)
                }
            }
        }
    }
}
