import QtQuick

// The on-screen display's card: a glyph, then the level (or a word: "Mic muted", "US"). Osd.qml shows it on
// screen; Settings > On-Screen Display draws it as the style and size samples. Sized by `size` from the Theme tokens.
//   size  compact | regular | large
Glass {
    id: card

    property string icon
    property real level                  // 1 is 100%
    property real fullAt: 1              // the level at a full bar
    property string label                // a word instead of the level
    property string size: "regular"
    readonly property int step: size === "compact" ? 0 : size === "large" ? 2 : 1
    readonly property int row: [Theme.iconMedium + Theme.spaceS * 2, Theme.iconMedium + Theme.spaceM * 2, Theme.iconLarge + Theme.spaceL * 2][step]
    readonly property int edge: [Theme.spaceM, Theme.spaceL, Theme.spaceXl][step]
    readonly property int textSize: [Theme.fontCaption, Theme.fontLabel, Theme.fontTitle][step]

    implicitWidth: Math.round(row * 5.5)
    implicitHeight: row
    radius: Math.min(height / 2, Theme.radiusLarge)
    strong: true

    Text {
        id: glyph
        anchors { left: parent.left; leftMargin: card.edge; verticalCenter: parent.verticalCenter }
        text: card.icon
        color: Theme.text
        font { family: Theme.iconFont; pixelSize: [Theme.glyph, Theme.glyphL, Theme.iconMedium + Theme.spaceXs][card.step] }
    }

    Text {   // a word or value ("Mic muted", "US") where there is no level to draw
        visible: card.label !== ""
        anchors { left: glyph.right; leftMargin: Theme.spaceM; right: parent.right; rightMargin: card.edge; verticalCenter: parent.verticalCenter }
        text: card.label
        elide: Text.ElideRight
        color: Theme.text
        font { family: Theme.font; pixelSize: card.textSize; weight: Font.Medium }
    }

    Text {   // the level as a number: a bar alone can't say 0 % from muted, or 45 from 50
        id: number
        visible: card.label === ""
        anchors { right: parent.right; rightMargin: card.edge; verticalCenter: parent.verticalCenter }
        width: card.textSize * 2.4
        horizontalAlignment: Text.AlignRight
        text: Math.round(card.level * 100)
        color: Theme.subtext
        font { family: Theme.font; pixelSize: card.textSize; weight: Font.Medium; features: { "tnum": 1 } }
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
            transform: Scale { xScale: Math.max(0, Math.min(1, card.level / card.fullAt)); Behavior on xScale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } } }
        }
    }
}
