import QtQuick
import QtQuick.Layouts

// A ready-made menu bar to choose, drawn as the bar it gives: each side's items by their own icons, on your
// wallpaper (Settings > Menu Bar). `sides` is { start, center, end } of item ids.
Item {
    id: strip
    required property string name
    property string about
    property var sides: ({})
    property bool chosen: false
    signal picked()

    Layout.fillWidth: true
    implicitHeight: words.y + words.height + Theme.spaceS
    activeFocusOnTab: true
    Keys.onReturnPressed: picked()
    Keys.onSpacePressed: picked()
    Accessible.role: Accessible.RadioButton
    Accessible.name: name
    Accessible.description: about + ". " + ["start", "center", "end"].map(s => side(s).map(i => BarItems.info(i).name).join(", ")).join("; ")
    Accessible.checked: chosen
    Accessible.onPressAction: picked()
    function side(s) { return Array.from(sides[s] ?? []).filter(i => i !== "controls") }

    DeskPicture {
        id: pic
        width: parent.width; height: 52
        shade: 0.35
        Repeater {
            model: ["start", "center", "end"]
            Rectangle {
                id: pill
                required property string modelData
                readonly property var items: strip.side(modelData)
                visible: items.length > 0
                x: modelData === "start" ? 10 : modelData === "end" ? parent.width - width - 10 : (parent.width - width) / 2
                y: 8
                width: row.width + 18; height: 24
                radius: Theme.radius === 0 ? 0 : 12
                color: Theme.islandGround
                Row {
                    id: row
                    anchors.centerIn: parent
                    spacing: 9
                    Repeater {
                        model: pill.items
                        Text {
                            required property string modelData
                            text: modelData === "clock" ? Sys.time() : BarItems.info(modelData).glyph
                            color: modelData === "workspaces" ? Theme.accent : Theme.text
                            font { family: modelData === "clock" ? Theme.font : Theme.iconFont; pixelSize: Theme.fontCaption }
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        anchors.fill: pic
        radius: Theme.radiusSmall
        color: "transparent"
        border { color: strip.chosen ? Theme.accent : area.containsMouse ? Theme.strokeStrong : Theme.stroke; width: strip.chosen ? 2 : 1 }
        FocusRing { visible: strip.activeFocus }
    }
    Text {
        id: words
        anchors { left: parent.left; right: parent.right; top: pic.bottom; topMargin: Theme.spaceS; leftMargin: 4 }
        text: (strip.chosen ? "\u{F012C} " : "") + "<b>" + strip.name + "</b>  " + strip.about
        textFormat: Text.StyledText
        wrapMode: Text.Wrap
        color: strip.chosen ? Theme.accent : Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: strip.picked() }
}
