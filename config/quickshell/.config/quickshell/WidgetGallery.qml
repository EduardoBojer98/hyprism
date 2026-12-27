import QtQuick

// Editing the widget panel, beside the column: the sizes of the tile you clicked, then the widgets that are not on it. A
// click adds one at the end.
Glass {
    id: gallery
    property bool shown: false
    property var board: null                      // the WidgetBoard it edits
    readonly property string pick: board?.picked ?? ""
    signal added()
    property bool fromRight: true
    readonly property int pad: Theme.spaceM
    strong: true
    radius: Theme.radiusPanel
    implicitHeight: list.implicitHeight + pad * 2
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: shown ? Theme.enter : Theme.exit; easing.type: Theme.easing } }
    transform: Translate { x: (1 - gallery.opacity) * (gallery.fromRight ? 1 : -1) * Theme.travel * 3 }

    MouseArea { anchors.fill: parent; Accessible.ignored: true }   // clicks between the rows stay here
    Flickable {
        anchors { fill: parent; margins: gallery.pad }
        contentHeight: list.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        Column {
            id: list
            width: parent.width
            spacing: 2
            Column {
                visible: gallery.pick !== ""
                width: parent.width
                spacing: Theme.spaceS
                bottomPadding: Theme.spaceM
                WidgetLabel { look: "title"; text: Widgets.all[gallery.pick]?.name ?? ""; leftPadding: Theme.spaceS; topPadding: Theme.spaceXs }
                WidgetSizes { x: Theme.spaceS; width: parent.width - x; widget: gallery.pick || "weather" }
                PillButton { x: Theme.spaceS; text: "Remove"; onClicked: { const id = gallery.pick; gallery.board.picked = ""; Widgets.remove(id) } }
            }
            WidgetLabel { look: "title"; text: Widgets.unused.length ? "Add a widget" : "Every widget is in use"; leftPadding: Theme.spaceS; topPadding: Theme.spaceXs }
            WidgetLabel { look: "caption"; width: parent.width; wrapMode: Text.Wrap; text: "Drag a widget to move it, or its lower right corner to resize it. Click it for its sizes."; leftPadding: Theme.spaceS; bottomPadding: Theme.spaceS }
            Repeater {
                model: Widgets.unused
                WidgetRow {
                    id: row
                    required property string modelData
                    readonly property var info: Widgets.all[modelData]
                    width: list.width; height: words.implicitHeight + Theme.spaceS * 2
                    label: "Add " + info.name
                    enabled: gallery.shown
                    onClicked: { Widgets.add(modelData); gallery.added() }
                    Text { id: mark; x: Theme.spaceS; anchors.verticalCenter: parent.verticalCenter; width: Theme.iconMedium; horizontalAlignment: Text.AlignHCenter; text: row.info.glyph; color: row.info.tone; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
                    Column {
                        id: words
                        anchors { left: mark.right; leftMargin: Theme.spaceS; right: parent.right; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                        WidgetLabel { width: parent.width; text: row.info.name; font.weight: Font.DemiBold }
                        WidgetLabel { width: parent.width; look: "caption"; text: row.info.about; wrapMode: Text.Wrap }
                    }
                }
            }
        }
    }
}
