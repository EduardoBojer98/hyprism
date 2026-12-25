import QtQuick

// A small drawing of one launcher style for Settings > Search & Launcher, in the active theme's colours, built
// like the real thing: Spotlight (a bar over a list), Panel (results beside a detail pane) and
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

        // Spotlight and Panel: one card, the field and its tabs on top, then what the style shows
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
                color: "transparent"; border { width: Math.max(1, card.s * 0.8); color: Theme.subtext }
            }
            Rectangle { x: 6 * card.s + box.fh * 0.7; y: (box.fh - height) / 2; width: parent.width * 0.24; height: Math.max(2, card.s * 1.6); radius: height / 2; color: Theme.muted }
            Row {   // the tabs
                x: 4 * card.s; y: box.fh; spacing: 3 * card.s
                Repeater { model: 4; Rectangle { required property int index; width: 10 * card.s; height: 5 * card.s; radius: height / 2; color: index === 0 ? Theme.fillActive : Theme.fill } }
            }

            // Spotlight: the suggestions as a list, the quick actions under it
            Column {
                visible: !card.panel
                x: 4 * card.s; y: box.fh + 8 * card.s; width: parent.width - 8 * card.s
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: parent.width; height: 9 * card.s; radius: card.r * 0.7
                        color: index === 0 ? Theme.fillActive : "transparent"
                        Rectangle { x: 3 * card.s; anchors.verticalCenter: parent.verticalCenter; width: 5 * card.s; height: width; radius: 1.5 * card.s; color: index === 0 ? Theme.accent : Theme.muted }
                        Rectangle { x: 12 * card.s; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.35; height: Math.max(1.5, card.s * 1.2); radius: height / 2; color: Theme.muted }
                    }
                }
                Item { width: 1; height: 3 * card.s }
                Row {
                    spacing: 2 * card.s
                    Repeater { model: 3; Rectangle { width: (box.width - 12 * card.s) / 3; height: 7 * card.s; radius: card.r * 0.7; color: Theme.fill } }
                }
            }

            // Panel: rows on the left, the inset preview on the right
            Item {
                visible: card.panel
                x: 0; y: box.fh + 7 * card.s; width: parent.width; height: parent.height - y
                Rectangle { x: parent.width * 0.62; y: 2 * card.s; width: parent.width * 0.38 - 4 * card.s; height: parent.height - 6 * card.s; radius: card.r; color: Theme.fill }
                Column {
                    x: 4 * card.s; y: 2 * card.s; width: parent.width * 0.62 - 8 * card.s; spacing: 1 * card.s
                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            width: parent.width; height: 11 * card.s; radius: card.r
                            color: index === 0 ? Theme.fillActive : "transparent"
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
