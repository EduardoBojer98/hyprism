import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs

// Now playing: the tile takes the cover's colours. One row: cover, track and play. Square: the cover edge to edge. Wide: the
// track, how far it is, and its controls. Large: the cover big above them.
WidgetBody {
    id: b
    readonly property var p: Sys.player
    readonly property bool playing: p?.isPlaying ?? false
    readonly property bool some: p !== null && Sys.track !== ""
    readonly property bool art: some && cover.status === Image.Ready
    readonly property bool square: cols === 2
    readonly property color ink: art ? Theme.onImage : Theme.text
    readonly property color quiet: art ? Qt.alpha(Theme.onImage, 0.78) : Theme.subtext
    readonly property bool timed: some && (p.lengthSupported ?? false) && p.length > 0
    full: art
    opens: some && (p.canRaise ?? false) ? "Open the player" : ""
    function go() { Widgets.close(); p.raise() }
    function clock(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0") }
    // MPRIS only reports the position when asked
    Timer { running: b.live && b.playing && (b.p?.positionSupported ?? false); interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: b.p.positionChanged() }

    MultiEffect {   // the cover, out of focus, as the light in the room
        anchors.fill: parent
        visible: b.art && !b.square
        source: cover
        blurEnabled: true; blur: 1; blurMax: 64
        saturation: 0.35; brightness: -0.12
    }
    Rectangle { anchors.fill: parent; visible: b.art && !b.square; color: Qt.rgba(0, 0, 0, 0.36) }
    ClippingRectangle {
        id: frame
        readonly property real across: b.square ? b.height : b.tall ? b.height - (b.pad + under.implicitHeight + Theme.spaceM * 2) : b.height - b.pad * 2
        x: b.square ? 0 : b.tall ? (b.width - across) / 2 : b.pad
        y: b.square ? 0 : b.pad
        width: across; height: across
        radius: b.square ? 0 : Theme.radius
        color: Theme.fill
        Text { anchors.centerIn: parent; anchors.verticalCenterOffset: b.square ? -Theme.spaceM : 0; visible: !b.art; text: "\u{F075A}"; color: b.tone; font { family: Theme.iconFont; pixelSize: Math.min(Theme.iconApp * (b.tall ? 2 : 1), frame.across * 0.5) } }
        Image {
            id: cover
            anchors.fill: parent
            source: b.p?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            sourceSize { width: 640; height: 640 }
            asynchronous: true
        }
    }
    // ---- square: the words on the cover
    Rectangle {
        visible: b.square && b.art
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 0.72
        gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.8; color: Qt.rgba(0, 0, 0, 0.82) } }
    }
    Control { visible: b.square && b.some; anchors.centerIn: parent; main: true; onCover: true; glyph: b.playing ? "\u{F03E4}" : "\u{F040A}"; label: b.playing ? "Pause" : "Play"; onClicked: b.p.togglePlaying() }
    Column {
        visible: b.square
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad - 2 }
        WidgetLabel { width: parent.width; text: b.some ? b.p.trackTitle : "Nothing playing"; color: b.ink; font.weight: Font.DemiBold }
        WidgetLabel { width: parent.width; look: "caption"; text: b.some ? b.p.trackArtist : "Start something in any player"; color: b.quiet }
    }
    // ---- wide: beside the cover; large: under it
    Column {
        id: under
        visible: b.wide
        x: b.tall ? b.pad : frame.x + frame.width + b.pad
        y: b.tall ? b.height - height - b.pad + Theme.spaceXs : (b.height - height) / 2
        width: b.width - x - b.pad - (b.rows === 1 ? beside.width + Theme.spaceS : 0)
        spacing: b.rows === 1 ? 0 : Theme.spaceS
        Item {
            width: parent.width; height: words.height
            Column {
                id: words
                width: parent.width - (dance.visible ? dance.width + Theme.spaceS : 0)
                WidgetLabel { width: parent.width; text: b.some ? b.p.trackTitle : "Nothing playing"; color: b.ink; font { pixelSize: b.rows === 1 ? Theme.fontTitle : Theme.fontHeading; weight: Font.Bold } }
                WidgetLabel { width: parent.width; text: b.some ? b.p.trackArtist : "Start something in any player and it shows up here."; color: b.quiet; wrapMode: b.some || b.rows === 1 ? Text.NoWrap : Text.Wrap }
            }
            WidgetBars { id: dance; visible: b.some && b.rows > 1; anchors { right: parent.right; top: parent.top; topMargin: Theme.spaceXs } playing: b.playing && b.live; tone: b.art ? Theme.onImage : b.tone }
        }
        Item {
            visible: b.timed && b.rows > 1
            width: parent.width; height: at.implicitHeight + 8
            readonly property real part: b.timed ? Math.min(1, b.p.position / b.p.length) : 0
            Rectangle { width: parent.width; height: 5; radius: 2.5; color: Qt.alpha(b.ink, 0.2); Rectangle { width: Math.max(5, parent.width * parent.parent.part); height: 5; radius: 2.5; color: b.ink } }
            WidgetLabel { id: at; y: 8; look: "caption"; color: b.quiet; text: b.timed ? b.clock(b.p.position) : "" }
            WidgetLabel { y: 8; anchors.right: parent.right; look: "caption"; color: b.quiet; text: b.timed ? b.clock(b.p.length) : "" }
        }
        Controls { visible: b.some && b.rows > 1; anchors.horizontalCenter: parent.horizontalCenter }
    }
    Controls { id: beside; visible: b.wide && b.rows === 1 && b.some; anchors { right: parent.right; rightMargin: b.pad; verticalCenter: parent.verticalCenter } }

    component Controls: Row {
        spacing: Theme.spaceS
        Control { anchors.verticalCenter: parent.verticalCenter; enabled: b.p?.canGoPrevious ?? false; glyph: "\u{F04AE}"; label: "Previous"; onClicked: b.p.previous() }
        Control { main: true; glyph: b.playing ? "\u{F03E4}" : "\u{F040A}"; label: b.playing ? "Pause" : "Play"; onClicked: b.p.togglePlaying() }
        Control { anchors.verticalCenter: parent.verticalCenter; enabled: b.p?.canGoNext ?? false; glyph: "\u{F04AD}"; label: "Next"; onClicked: b.p.next() }
    }
    component Control: WidgetRow {
        id: control
        property string glyph
        property bool main: false      // play: a disc in the ink with the glyph cut out of it
        property bool onCover: false
        width: main ? 46 : 36; height: width; radius: Theme.radius === 0 ? 0 : width / 2
        opacity: enabled ? 1 : 0.35
        color: main && !onCover ? (lit ? Qt.alpha(b.ink, 0.86) : b.ink) : onCover ? Qt.rgba(0, 0, 0, lit ? 0.65 : 0.45) : lit ? Qt.alpha(b.ink, 0.16) : "transparent"
        Text { anchors.centerIn: parent; text: control.glyph; color: control.main && !control.onCover ? (b.art ? Theme.paperInk : Theme.base) : control.onCover ? Theme.onImage : b.ink; font { family: Theme.iconFont; pixelSize: control.main ? Theme.iconLarge - 4 : Theme.iconMedium + 2 } }
    }
}
