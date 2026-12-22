import QtQuick

// A small drawing of one launcher style for Settings > Search & Launcher, in the active theme's colours, built
// like the real thing: Spotlight (a bar and three suggestion tiles), Panel (results beside a detail pane) and
// Launchpad (a search pill over a grid of icons on the darkened screen). Click to pick it.
Item {
    id: card
    required property var spec          // a Launcher.styles entry
    property string label
    property string about
    property bool chosen: false
    signal picked()

    readonly property real s: width / 200                  // drawing scale
    readonly property bool pad: spec.bare ?? false
    readonly property bool panel: spec.pane ?? false
    readonly property real r: (Theme.radius === 0 ? 0 : 5) * s

    implicitHeight: shot.height + text.implicitHeight + Theme.spaceS

    Rectangle {
        id: shot
        width: parent.width
        height: Math.round(width * 0.62)
        radius: Theme.radiusSmall
        color: Theme.base
        clip: true
        border { color: card.chosen ? Theme.accent : area.containsMouse ? Theme.strokeStrong : Theme.stroke; width: card.chosen ? 2 : 1 }

        Rectangle { width: parent.width; height: 7 * card.s; color: Theme.glass }   // the bar
        Rectangle { anchors.fill: parent; color: Theme.shadow; opacity: card.pad ? 0.7 : 0.15 }

        // Launchpad: a search pill, then rows of icon squares straight on the screen
        Item {
            visible: card.pad
            anchors.fill: parent
            Rectangle {
                x: (parent.width - width) / 2; y: 14 * card.s
                width: parent.width * 0.3; height: 9 * card.s; radius: height / 2
                color: Theme.fill; border { width: 1; color: Theme.stroke }
                Rectangle { x: 4 * card.s; anchors.verticalCenter: parent.verticalCenter; width: parent.height * 0.4; height: width; radius: width / 2; color: "transparent"; border { width: Math.max(1, card.s * 0.8); color: Theme.subtext } }
            }
            Grid {
                x: (parent.width - width) / 2; y: 32 * card.s
                columns: 6; spacing: 7 * card.s
                Repeater {
                    model: 18
                    Item {
                        required property int index
                        width: 18 * card.s; height: 22 * card.s
                        Rectangle { width: parent.width; height: width; radius: 5 * card.s; color: index % 5 === 0 ? Theme.accent : Theme.fillHover; opacity: index % 5 === 0 ? 0.85 : 1 }
                        Rectangle { x: parent.width * 0.2; y: parent.width + 3 * card.s; width: parent.width * 0.6; height: Math.max(1.5, card.s); radius: height / 2; color: Theme.muted }
                    }
                }
            }
        }

        // Spotlight and Panel: one card, the field on top, a hairline, then what the style shows
        Item {
            id: box
            visible: !card.pad
            width: shot.width * (card.panel ? 0.72 : 0.56)
            height: card.panel ? shot.height * 0.62 : shot.height * 0.5
            x: (shot.width - width) / 2; y: shot.height * 0.2
            readonly property real fh: 13 * card.s
            Rectangle { anchors.fill: parent; radius: card.r * 1.6; color: Theme.glassStrong; border { width: 1; color: Theme.stroke } }
            Rectangle {   // lens and the typed text
                x: 6 * card.s; y: (box.fh - height) / 2; width: box.fh * 0.36; height: width; radius: width / 2
                color: "transparent"; border { width: Math.max(1, card.s * 0.8); color: Theme.accent }
            }
            Rectangle { x: 6 * card.s + box.fh * 0.7; y: (box.fh - height) / 2; width: parent.width * 0.24; height: Math.max(2, card.s * 1.6); radius: height / 2; color: Theme.muted }
            Row {   // the mode buttons
                anchors { right: parent.right; rightMargin: 6 * card.s }
                y: (box.fh - height) / 2; spacing: 3 * card.s
                Repeater { model: 4; Rectangle { width: 7 * card.s; height: Math.max(2, card.s * 1.6); radius: height / 2; color: Theme.subtext; opacity: 0.6 } }
            }
            Rectangle { y: box.fh; width: parent.width; height: 1; color: Theme.stroke }

            // Spotlight: three suggestion tiles
            Row {
                visible: !card.panel
                x: (parent.width - width) / 2; y: box.fh + 8 * card.s
                spacing: 5 * card.s
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: 24 * card.s; height: 30 * card.s; radius: card.r
                        color: index === 0 ? Theme.accentWash : Theme.fill
                        Rectangle { x: (parent.width - width) / 2; y: 4 * card.s; width: 13 * card.s; height: width; radius: 3 * card.s; color: index === 0 ? Theme.accent : Theme.fillHover }
                        Rectangle { x: parent.width * 0.2; y: 22 * card.s; width: parent.width * 0.6; height: Math.max(1.5, card.s); radius: height / 2; color: Theme.muted }
                    }
                }
            }

            // Panel: a top hit and rows on the left, the detail pane on the right
            Item {
                visible: card.panel
                x: 0; y: box.fh + 1; width: parent.width; height: parent.height - y
                Rectangle { x: parent.width * 0.62; width: 1; height: parent.height; color: Theme.stroke }
                Column {
                    x: 4 * card.s; y: 4 * card.s; width: parent.width * 0.62 - 8 * card.s; spacing: 3 * card.s
                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            width: parent.width; height: (index === 0 ? 16 : 11) * card.s; radius: card.r
                            color: index === 0 ? Theme.accentWash : "transparent"
                            Rectangle { x: 3 * card.s; anchors.verticalCenter: parent.verticalCenter; width: parent.height * 0.62; height: width; radius: 2 * card.s; color: index === 0 ? Theme.accent : Theme.fillHover }
                            Rectangle { x: 3 * card.s + parent.height * 0.62 + 3 * card.s; anchors.verticalCenter: parent.verticalCenter; width: parent.width * (index === 0 ? 0.4 : 0.3); height: Math.max(1.5, card.s * 1.3); radius: height / 2; color: Theme.muted }
                        }
                    }
                }
                Column {
                    x: parent.width * 0.62 + 6 * card.s; y: 6 * card.s; spacing: 4 * card.s
                    Rectangle { width: 16 * card.s; height: width; radius: 4 * card.s; color: Theme.fillHover }
                    Rectangle { width: 24 * card.s; height: Math.max(2, card.s * 1.8); radius: height / 2; color: Theme.text; opacity: 0.8 }
                    Rectangle { width: 14 * card.s; height: 5 * card.s; radius: height / 2; color: Theme.accent }
                }
            }
        }
    }

    Column {
        id: text
        anchors { top: shot.bottom; topMargin: Theme.spaceS; left: parent.left; right: parent.right }
        spacing: 2
        Text {
            width: parent.width
            text: (card.chosen ? "\u{F012C}  " : "") + card.label
            elide: Text.ElideRight
            color: card.chosen ? Theme.accent : Theme.text
            font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold }
        }
        Text {
            width: parent.width
            text: card.about
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
    }

    MouseArea {
        id: area
        Accessible.role: Accessible.RadioButton
        Accessible.name: "Launcher style " + card.label
        Accessible.checkable: true
        Accessible.checked: card.chosen
        Accessible.onPressAction: card.picked()
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.picked()
    }
}
