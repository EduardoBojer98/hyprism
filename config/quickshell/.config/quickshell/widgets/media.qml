import QtQuick
import qs

// Now playing. Small: the cover, edge to edge, with play on it. Medium: the cover, the track, and its controls.
WidgetBody {
    id: b
    readonly property var p: Sys.player
    readonly property bool playing: p?.isPlaying ?? false
    readonly property bool some: p !== null && Sys.track !== ""
    readonly property color over: Theme.onImage
    opens: some && (p.canRaise ?? false) ? "Open the player" : ""
    function go() { Widgets.close(); p.raise() }
    // MPRIS only reports the position when asked
    Timer { running: b.live && b.playing && (b.p?.positionSupported ?? false); interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: b.p.positionChanged() }

    Rectangle {
        width: b.height; height: b.height
        color: Theme.fill
        Text { anchors.centerIn: parent; anchors.verticalCenterOffset: b.some || b.wide ? 0 : -Theme.spaceM; visible: cover.status !== Image.Ready; text: "\u{F075A}"; color: Theme.muted; font { family: Theme.iconFont; pixelSize: Theme.iconApp } }
        Image {
            id: cover
            anchors.fill: parent
            source: b.p?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            sourceSize { width: b.height * 2; height: b.height * 2 }
            asynchronous: true
        }
        Rectangle {   // the title's ground, on the cover
            visible: !b.wide && b.some
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.72
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.75; color: Qt.rgba(0, 0, 0, 0.8) }
            }
        }
        WidgetLabel {
            visible: !b.wide
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: b.pad }
            text: b.some ? b.p.trackTitle : "Nothing playing"
            color: b.some ? b.over : Theme.subtext
            horizontalAlignment: b.some ? Text.AlignLeft : Text.AlignHCenter
            font.weight: b.some ? Font.DemiBold : Font.Normal
        }
        Control { visible: !b.wide && b.some; anchors.centerIn: parent; big: true; onCover: true; glyph: b.playing ? "\u{F03E4}" : "\u{F040A}"; label: b.playing ? "Pause" : "Play"; onClicked: b.p.togglePlaying() }
    }

    Item {
        visible: b.wide
        anchors { left: parent.left; leftMargin: b.height + b.pad; right: parent.right; top: parent.top; bottom: parent.bottom; rightMargin: b.pad; topMargin: b.pad; bottomMargin: Theme.spaceS }
        WidgetLabel { id: title; width: parent.width; look: "title"; text: b.some ? b.p.trackTitle : "Nothing playing"; wrapMode: Text.Wrap; maximumLineCount: 2 }
        WidgetLabel { anchors.top: title.bottom; width: parent.width; look: "caption"; text: b.some ? b.p.trackArtist : "Start something in any player and it shows up here."; wrapMode: b.some ? Text.NoWrap : Text.Wrap }
        ClaudeMeter {
            id: along
            visible: b.some && (b.p.lengthSupported ?? false) && b.p.length > 0
            anchors { left: parent.left; right: parent.right; bottom: controls.top; bottomMargin: Theme.spaceXs }
            plain: true
            part: b.some && b.p.length > 0 ? b.p.position / b.p.length : 0
        }
        Row {
            id: controls
            visible: b.some
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            spacing: Theme.spaceXs
            Control { anchors.verticalCenter: parent.verticalCenter; enabled: b.p?.canGoPrevious ?? false; glyph: "\u{F04AE}"; label: "Previous"; onClicked: b.p.previous() }
            Control { big: true; glyph: b.playing ? "\u{F03E4}" : "\u{F040A}"; label: b.playing ? "Pause" : "Play"; onClicked: b.p.togglePlaying() }
            Control { anchors.verticalCenter: parent.verticalCenter; enabled: b.p?.canGoNext ?? false; glyph: "\u{F04AD}"; label: "Next"; onClicked: b.p.next() }
        }
    }
    component Control: WidgetRow {
        id: control
        property string glyph
        property bool big: false
        property bool onCover: false
        width: big ? 44 : 36; height: width; radius: Theme.radius === 0 ? 0 : width / 2
        opacity: enabled ? 1 : 0.35
        Rectangle { visible: control.onCover; z: -1; anchors.fill: parent; radius: control.radius; color: Qt.rgba(0, 0, 0, 0.5) }
        Text { anchors.centerIn: parent; text: control.glyph; color: control.onCover ? b.over : Theme.text; font { family: Theme.iconFont; pixelSize: control.big ? Theme.iconLarge : Theme.iconMedium } }
    }
}
