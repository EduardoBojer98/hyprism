import QtQuick
import QtQuick.Layouts

// One vital of the system dropdown: what it is, the figure with a few plain words, and a picture of it (the last
// readings as a graph for something that moves, a meter for something that fills up). At a warning the words and the
// picture take its colour and the tile a rim.
Rectangle {
    id: tile
    property string glyph
    property string title
    property string aside: ""        // beside the title: a temperature, a disk's folder
    property string asideFlag: ""
    property string value
    property string words: ""        // "Quiet", "7.4 GB free"
    property string flag: ""
    property real part: -1           // 0..1: a meter; below 0: the graph of `history`
    property string history: ""      // a Metrics id
    readonly property string worst: flag.length >= asideFlag.length ? flag : asideFlag

    Layout.fillWidth: true
    Layout.preferredWidth: 1         // two to a row, the same width
    implicitHeight: box.implicitHeight + 2 * Theme.spaceS + 4
    radius: Theme.radius
    color: Theme.fill
    border { width: worst ? 1 : 0; color: Sensors.flagTone(worst) }
    Accessible.role: Accessible.StaticText
    Accessible.name: [title, value, words, aside].filter(x => x).join(", ")

    ColumnLayout {
        id: box
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceS + 2 }
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceXs + 2
            Text { text: tile.glyph; color: Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.fontSize } }
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: tile.title; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium } }
            Text { visible: text !== ""; text: tile.aside + tile.asideFlag; color: tile.asideFlag ? Sensors.flagTone(tile.asideFlag) : Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: tile.asideFlag ? Font.DemiBold : Font.Normal; features: { "tnum": 1 } } }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceS
            Text { text: tile.value || "–"; color: Theme.text; font { family: Theme.displayFont; pixelSize: Theme.fontHeading; weight: Theme.displayWeight; features: { "tnum": 1 } } }
            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignBaseline
                elide: Text.ElideRight
                text: tile.words
                color: tile.flag ? Sensors.flagTone(tile.flag) : Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption; weight: tile.flag ? Font.DemiBold : Font.Normal; features: { "tnum": 1 } }
            }
        }
        Item {   // the same room for a graph and a meter, so the tiles line up
            Layout.fillWidth: true
            Layout.topMargin: 2
            implicitHeight: 18
            SystemGraph { visible: tile.part < 0; anchors.fill: parent; values: Metrics.history[tile.history] ?? []; ceiling: 100; flag: tile.flag }
            SystemMeter { visible: tile.part >= 0; width: parent.width; anchors.bottom: parent.bottom; part: tile.part; flag: tile.flag }
        }
    }
}
