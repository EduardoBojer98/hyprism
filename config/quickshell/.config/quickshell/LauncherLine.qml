import Quickshell
import Quickshell.Widgets
import QtQuick

// Launcher part: one line, the same on the suggestions and in the results: an app's icon (or a glyph on a small plate),
// the title, and what it is or where it lives in a quieter tone after it. The row around it draws the selection.
Item {
    id: line
    property var item
    property bool current: false
    property bool big: false                              // the best match: a larger icon, the subtitle under the title
    readonly property string look: Launcher.rows          // standard | compact | cards | text (no icons)
    readonly property int iconSize: big ? Theme.iconApp - Theme.spaceS : look === "compact" ? 22 : look === "cards" ? Theme.iconLarge + Theme.spaceXs : 28
    readonly property bool sub: Launcher.about(item) !== "" && Config.launcher.subtitles
    readonly property bool stacked: big || look === "cards"
    readonly property real textX: words.x                 // where the title starts: headings and "Show all" line up with it

    Item {
        id: icon
        visible: line.look !== "text"
        anchors { left: parent.left; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        width: line.iconSize; height: width
        IconImage {
            anchors.fill: parent
            visible: !!line.item?.icon
            source: line.item?.icon ? Quickshell.iconPath(line.item.icon, "application-x-executable") : ""
        }
        Rectangle {
            anchors.fill: parent
            visible: !line.item?.icon
            radius: Launcher.corner === 0 ? 0 : width * 0.28
            color: Theme.fill
            Text {
                anchors.centerIn: parent
                text: line.item?.glyph ?? ""
                color: line.current ? Theme.accent : Theme.text
                font { family: Theme.iconFont; pixelSize: Math.round(line.iconSize * 0.58) }
            }
        }
    }
    Item {
        id: words
        anchors { left: line.look !== "text" ? icon.right : parent.left; leftMargin: Theme.spaceM; right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
        height: title.height + (line.stacked && line.sub ? subtitle.height : 0)
        Text {
            id: title
            width: Math.min(implicitWidth, parent.width)
            text: line.item?.title ?? ""
            elide: Text.ElideRight
            color: Theme.text
            font { family: Launcher.rowFont; pixelSize: line.big ? Theme.fontTitle : Theme.fontSize; weight: line.big ? Font.DemiBold : Font.Medium }
        }
        Text {
            id: subtitle
            x: line.stacked ? 0 : title.width + Theme.spaceS + 2
            y: line.stacked ? title.height : title.baselineOffset - baselineOffset
            width: parent.width - x
            visible: line.sub && width > 48   // no room for more than an ellipsis: leave it out
            text: Launcher.about(line.item)
            elide: line.item?.key?.startsWith("file:") ? Text.ElideMiddle : Text.ElideRight
            color: Theme.subtext
            font { family: Launcher.rowFont; pixelSize: Theme.fontLabel }
        }
    }
}
