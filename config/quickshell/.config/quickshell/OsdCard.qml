import QtQuick
import Quickshell.Widgets

// The on-screen display's card in one of four designs: a glyph with the level, or with a word ("Mic muted", "US").
// Osd.qml shows it on screen; Settings > On-Screen Display draws it as the samples.
//   look  bar (a slim level beside the glyph) | tile (a square: large glyph, number, ten cells)
//         | fill (the card itself fills up) | column (an upright level)
//   size  compact | regular | large
Glass {
    id: card

    property string icon
    property real level                  // 1 is 100%
    property real fullAt: 1              // the level at a full bar
    property string label                // a word instead of the level
    property var lock: null              // { kind: "caps" | "num", on }: its keycap for the glyph
    property string look: "bar"
    property string size: "regular"
    readonly property int step: size === "compact" ? 0 : size === "large" ? 2 : 1
    readonly property int row: [Theme.iconMedium + Theme.spaceS * 2, Theme.iconMedium + Theme.spaceM * 2, Theme.iconLarge + Theme.spaceL * 2][step]
    readonly property int edge: [Theme.spaceM, Theme.spaceL, Theme.spaceXl][step]
    readonly property int textSize: [Theme.fontCaption, Theme.fontLabel, Theme.fontTitle][step]
    readonly property int numberSize: [Theme.fontTitle, Theme.fontHeading, Theme.fontDisplay][step]
    readonly property int glyphSize: [Theme.glyph, Theme.glyphL, Theme.iconMedium + Theme.spaceXs][step]
    readonly property real grow: Math.max(1, Theme.fontScale)   // the narrow designs widen with the text
    readonly property real part: Math.max(0, Math.min(1, level / fullAt))
    readonly property string percent: Math.round(level * 100)

    implicitWidth: body.implicitWidth
    implicitHeight: body.implicitHeight
    radius: Math.min(width / 2, height / 2, Theme.radiusLarge)
    strong: true

    Loader {
        id: body
        anchors.fill: parent
        sourceComponent: ({ tile: tileBody, fill: fillBody, column: columnBody })[card.look] ?? barBody
    }

    // the glyph, or a lock key's keycap from the bar, going down and up once like the key you pressed
    component Mark: Item {
        id: mark
        property string icon
        property var lock: null
        property int size
        property color tone: Theme.text
        property color lit: Theme.accent
        implicitWidth: glyph.implicitWidth
        implicitHeight: glyph.implicitHeight
        onLockChanged: if (lock && Theme.moves) press.restart()
        Text {
            id: glyph
            text: mark.icon
            color: mark.tone
            opacity: mark.lock ? 0 : 1   // keeps its place: the keycap is drawn over it
            font { family: Theme.iconFont; pixelSize: mark.size }
        }
        BarIcon {
            id: keycap
            anchors.centerIn: glyph
            visible: mark.lock !== null
            kind: mark.lock?.kind ?? ""
            on: mark.lock?.on ?? false
            tone: mark.tone
            mark: mark.lit
            size: mark.size + 4
            SequentialAnimation {
                id: press
                NumberAnimation { target: keycap; property: "scale"; to: 0.8; duration: Theme.islandPressIn; easing.type: Theme.easing }
                NumberAnimation { target: keycap; property: "scale"; to: 1; duration: Theme.islandPressOut; easing.type: Theme.easing }
            }
        }
    }
    component Word: Text {
        color: Theme.text
        elide: Text.ElideRight
        font { family: Theme.font; weight: Font.Medium; features: { "tnum": 1 } }
    }
    component Glide: NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing }

    Component {
        id: barBody
        Item {
            implicitWidth: Math.round(card.row * 5.5)
            implicitHeight: card.row
            Mark {
                id: glyph
                anchors { left: parent.left; leftMargin: card.edge; verticalCenter: parent.verticalCenter }
                icon: card.icon; lock: card.lock; size: card.glyphSize
            }
            Word {   // what the keys type now
                id: sample
                visible: card.lock !== null
                anchors { right: parent.right; rightMargin: card.edge; verticalCenter: parent.verticalCenter }
                text: card.lock?.kind === "num" ? (card.lock.on ? "123" : "\u2190\u2191\u2192") : card.lock?.on ? "ABC" : "abc"
                color: card.lock?.on ? Theme.accent : Theme.subtext
                font { pixelSize: card.textSize; weight: Font.DemiBold }
            }
            Word {
                visible: card.label !== ""
                anchors { left: glyph.right; leftMargin: Theme.spaceM; right: card.lock ? sample.left : parent.right; rightMargin: card.lock ? Theme.spaceS : card.edge; verticalCenter: parent.verticalCenter }
                text: card.label
                font.pixelSize: card.textSize
            }
            Word {   // the level as a number: a bar alone can't say 0 % from muted, or 45 from 50
                id: number
                visible: card.label === ""
                anchors { right: parent.right; rightMargin: card.edge; verticalCenter: parent.verticalCenter }
                width: card.textSize * 2.4
                horizontalAlignment: Text.AlignRight
                text: card.percent
                color: Theme.subtext
                font.pixelSize: card.textSize
            }
            Rectangle {
                visible: card.label === ""
                anchors { left: glyph.right; leftMargin: Theme.spaceM; right: number.left; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                height: Math.max(4, Math.round(card.row / 8))
                radius: Math.min(height / 2, Theme.radiusSmall)
                color: Theme.fill
                Rectangle {   // the level: a scale from the left, not a width change (no layout per frame)
                    width: parent.width
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent
                    transform: Scale { xScale: card.part; Behavior on xScale { Glide {} } }
                }
            }
        }
    }

    Component {
        id: tileBody
        Item {
            implicitWidth: Math.round([116, 148, 196][card.step] * card.grow)
            implicitHeight: implicitWidth
            Column {
                anchors.centerIn: parent
                width: parent.width - card.edge * 2
                spacing: [Theme.spaceXs, Theme.spaceS, Theme.spaceM][card.step]
                Mark {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: card.icon; lock: card.lock; size: [Theme.iconLarge, Theme.iconApp, Theme.iconApp + Theme.spaceL][card.step]
                }
                Word {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    text: card.label || card.percent
                    font { family: card.label ? Theme.font : Theme.displayFont; pixelSize: card.label ? card.textSize : card.numberSize; weight: card.label ? Font.Medium : Theme.displayWeight }
                }
                Row {   // ten cells, the last lit one as full as the level says
                    id: cells
                    visible: card.label === ""
                    spacing: 3
                    Repeater {
                        model: 10
                        Rectangle {
                            id: cell
                            required property int index
                            width: (cells.parent.width - cells.spacing * 9) / 10
                            height: [5, 6, 8][card.step]
                            radius: Math.min(2, Theme.radiusSmall)
                            color: Theme.fill
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, card.part * 10 - cell.index))
                                height: parent.height
                                radius: parent.radius
                                color: Theme.accent
                            }
                        }
                    }
                }
            }
        }
    }

    // the glyph and the value, drawn twice by "fill": in the text colour, and in the accent's where the level covers them
    component Face: Item {
        id: face
        property color tone: Theme.text
        Mark {
            id: faceMark
            anchors { left: parent.left; leftMargin: card.edge; verticalCenter: parent.verticalCenter }
            icon: card.icon; lock: card.lock; size: card.glyphSize
            tone: face.tone; lit: face.tone
        }
        Word {
            anchors { left: faceMark.right; leftMargin: Theme.spaceM; right: parent.right; rightMargin: card.edge; verticalCenter: parent.verticalCenter }
            horizontalAlignment: card.label ? Text.AlignLeft : Text.AlignRight
            text: card.label || card.percent
            color: face.tone
            font { pixelSize: card.label ? card.textSize : card.numberSize; weight: Font.DemiBold }
        }
    }
    Component {
        id: fillBody
        ClippingRectangle {
            implicitWidth: Math.round(card.row * 4.6)
            implicitHeight: card.row + Theme.spaceS
            radius: card.radius
            color: "transparent"
            Face { width: card.width; height: card.height }
            Item {
                clip: true
                width: card.width * (card.label === "" ? card.part : card.lock?.on ? 1 : 0)   // a lock key that is on fills it
                height: card.height
                Behavior on width { Glide {} }
                Rectangle { anchors.fill: parent; color: Theme.accent }
                Face { width: card.width; height: card.height; tone: Theme.accentText }
            }
        }
    }

    Component {
        id: columnBody
        Item {
            id: column
            implicitWidth: Math.round([56, 68, 88][card.step] * card.grow)
            implicitHeight: card.label ? word.y + word.height + card.edge : Math.round([176, 224, 296][card.step] * card.grow)
            Word {
                id: word
                x: Theme.spaceXs
                y: card.label ? columnMark.y + columnMark.height + Theme.spaceXs : card.edge
                width: parent.width - 2 * x
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                maximumLineCount: 3
                text: card.label || card.percent
                font { pixelSize: card.label ? card.textSize : card.numberSize; weight: card.label ? Font.Medium : Font.DemiBold }
            }
            Mark {
                id: columnMark
                anchors.horizontalCenter: parent.horizontalCenter
                y: card.label ? card.edge : column.height - height - card.edge
                icon: card.icon; lock: card.lock; size: card.glyphSize
            }
            Rectangle {
                visible: card.label === ""
                anchors { horizontalCenter: parent.horizontalCenter; top: word.bottom; topMargin: Theme.spaceS; bottom: columnMark.top; bottomMargin: Theme.spaceS }
                width: Math.round(column.width * 0.3)
                radius: Math.min(width / 2, Theme.radiusSmall)
                color: Theme.fill
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: parent.height * card.part
                    radius: Math.min(parent.radius, height / 2)
                    color: Theme.accent
                    Behavior on height { Glide {} }
                }
            }
        }
    }
}
