import QtQuick

// The words in a Control Center slider's track (cards): what it changes, and its value. ControlCenterBar draws them
// twice, in the fill's ink and in the track's, each cut where the fill ends.
Item {
    id: words
    required property Item bar           // the ControlCenterBar
    property color ink
    property color dim
    height: bar.trackH
    Text {
        anchors { left: parent.left; leftMargin: Theme.ccWell + Theme.spaceS; right: pct.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
        text: words.bar.label
        elide: Text.ElideRight
        color: words.ink
        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
    }
    Text {
        id: pct
        anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        text: words.bar.filled ? Math.round(words.bar.v * 100) + "%" : words.bar.hint !== "" ? "Muted" : "0%"
        color: words.dim
        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; features: { "tnum": 1 } }
    }
}
