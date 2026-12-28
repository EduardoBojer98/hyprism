import QtQuick
import QtQuick.Layouts

// A panel's headline, the same in every panel as in the calendar: a big figure (or a glyph) in the accent, the
// title, and a line under it. Anything put inside sits at the right end (a switch, a button).
//   PanelHead { big: "80%"; title: "Sound"; sub: "Speakers" }
Item {
    id: head
    property string big: ""          // the figure ("21", "80%"); empty: `glyph` instead, or nothing
    property string glyph: ""         // a Nerd Font icon in the figure's place
    property string title
    property string sub: ""
    property color figureColor: Theme.accent
    default property alias trailing: end.data

    Layout.fillWidth: true
    implicitHeight: Math.max(row.implicitHeight, end.childrenRect.height)
    implicitWidth: row.implicitWidth + end.childrenRect.width + Theme.spaceM

    Row {
        id: row
        anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
        spacing: Theme.spaceM
        Text {
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: head.big !== "" ? head.big : head.glyph
            color: head.figureColor
            font {
                family: head.big !== "" ? Theme.displayFont : Theme.iconFont
                pixelSize: head.big !== "" ? Theme.fontHero : Theme.iconLarge
                weight: Theme.displayWeight
                features: { "tnum": 1 }
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, head.width - x - end.childrenRect.width - Theme.spaceM - 4)
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: Tr.t(head.title)
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold }
            }
            Text {
                visible: text !== ""
                width: parent.width
                elide: Text.ElideRight
                text: head.sub
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
            }
        }
    }
    Item {
        id: end
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: childrenRect.width; height: childrenRect.height
    }
}
