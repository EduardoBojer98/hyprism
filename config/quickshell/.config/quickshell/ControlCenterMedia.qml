import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// What plays: the cover, the track and its controls, on a card washed in the cover's colours. One row, or `square` (the
// controls under the words). A block of the Control Center and the media flyout.
Rectangle {
    id: card
    property bool square: false
    property bool idle: Sys.player === null   // only the editor shows it while nothing plays
    readonly property int inset: Math.max(Theme.ccInset, Math.min(Theme.spaceM, radius / 3))
    implicitHeight: Theme.ccWell + 12 + Theme.ccInset * 2
    radius: Theme.radiusLarge
    color: Theme.fill
    Accessible.role: Accessible.Grouping
    Accessible.name: "Media"

    Image {
        id: tintArt
        anchors.fill: parent
        visible: false
        source: Sys.player?.trackArtUrl ?? ""
        fillMode: Image.PreserveAspectCrop
        sourceSize { width: 64; height: 64 }
    }
    Rectangle { id: tintMask; anchors.fill: parent; radius: card.radius; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        visible: tintArt.status === Image.Ready
        source: tintArt
        blurEnabled: true; blur: 1; blurMax: 48
        saturation: 0.2
        opacity: Theme.light ? 0.45 : 0.4
        maskEnabled: true; maskSource: tintMask
    }
    ClippingRectangle {
        id: cover
        x: card.inset
        y: card.square ? card.inset : (parent.height - height) / 2
        width: Math.min(Theme.ccWell + 12, card.square ? card.height - card.inset - words.height - controls.height - Theme.spaceS : card.height - Theme.spaceS * 2); height: width
        radius: Theme.radiusSmall
        color: Theme.fillHover
        Image {
            anchors.fill: parent
            source: Sys.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            sourceSize { width: 88; height: 88 }
            visible: status === Image.Ready
        }
        Text { anchors.centerIn: parent; visible: !Sys.player?.trackArtUrl; text: "\u{F075A}"; color: Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
    }
    Column {
        id: words
        x: card.square ? card.inset : cover.x + cover.width + Theme.spaceS
        y: card.square ? cover.y + cover.height + Theme.spaceXs : (parent.height - height) / 2
        width: (card.square ? parent.width - card.inset : controls.x - Theme.spaceXs) - x
        Text { width: parent.width; text: card.idle ? "Media" : Sys.player?.trackTitle || Sys.player?.identity || ""; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold } }
        Text { width: parent.width; text: card.idle ? "While something plays" : Sys.player?.trackArtist || Sys.player?.identity || ""; color: Theme.subtext; elide: Text.ElideRight; font { family: Theme.font; pixelSize: Theme.fontCaption } }
    }
    Row {
        id: controls
        x: card.square ? (parent.width - width) / 2 : parent.width - width - card.inset + 4
        y: card.square ? parent.height - height - Theme.spaceXs : (parent.height - height) / 2
        spacing: 2
        Repeater {
            model: [["\u{F04AE}", "Previous", Sys.player?.canGoPrevious ?? false, () => Sys.player.previous()],
                    [Sys.player?.isPlaying ? "\u{F03E4}" : "\u{F040A}", Sys.player?.isPlaying ? "Pause" : "Play", Sys.player?.canTogglePlaying ?? false, () => Sys.player.togglePlaying()],
                    ["\u{F04AD}", "Next", Sys.player?.canGoNext ?? false, () => Sys.player.next()]]
            IslandButton {
                required property var modelData
                required property int index
                size: Theme.ccWell; glyphSize: index === 1 ? 22 : 18
                plate: index === 1
                glyph: modelData[0]
                label: modelData[1]
                enabled: modelData[2]
                activeFocusOnTab: true
                Keys.onSpacePressed: clicked()
                Keys.onReturnPressed: clicked()
                FocusRing { radius: width / 2 }
                onClicked: modelData[3]()
            }
        }
    }
}
