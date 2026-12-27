import QtQuick
import "WidgetGrid.js" as Grid

// One layout of the Control Center to choose from (its Settings page): a small drawing of its standard blocks, its name and
// how it works. The drawing is packed like the panel, so it can't differ from it.
Rectangle {
    id: card
    required property string layoutId
    readonly property var it: ControlCenter.layouts[layoutId]
    readonly property bool chosen: ControlCenter.layout === layoutId
    readonly property int columns: layoutId === "shelf" ? 8 : 4
    readonly property var packed: Grid.pack(it.blocks.filter(b => !b.startsWith("media:")), columns)
    readonly property int rows: Math.min(packed.rows, 7)
    readonly property real unitY: Math.min(layoutId === "orbs" ? 15 : 13, drawing.height / rows)
    readonly property real unitX: layoutId === "orbs" ? unitY : layoutId === "shelf" ? 13 : 16
    function choose() { Config.set("controlCenter", "layout", layoutId) }

    implicitHeight: words.y + words.implicitHeight + Theme.spaceM
    radius: Theme.radius
    color: chosen ? Theme.accentWash : area.containsMouse ? Theme.fillHover : Theme.fill
    border { width: chosen ? 2 : 1; color: chosen ? Theme.accent : Theme.stroke }
    activeFocusOnTab: true
    Keys.onSpacePressed: choose()
    Keys.onReturnPressed: choose()
    FocusRing {}
    Accessible.role: Accessible.RadioButton
    Accessible.name: it.name
    Accessible.description: it.about
    Accessible.checkable: true
    Accessible.checked: chosen
    Accessible.focusable: true
    Accessible.onPressAction: choose()

    Item {
        id: drawing
        y: Theme.spaceM
        width: parent.width; height: 84
        Item {
            anchors.centerIn: parent
            width: card.columns * card.unitX; height: card.rows * card.unitY
            Repeater {
                model: Object.keys(card.packed.cells).filter(id => card.packed.cells[id].y < card.rows)
                Rectangle {
                    required property string modelData
                    readonly property var at: card.packed.cells[modelData]
                    readonly property bool lit: ["wifi", "darkmode"].includes(modelData)
                    x: at.x * card.unitX; y: at.y * card.unitY
                    width: at.w * card.unitX - 2; height: at.h * card.unitY - 2
                    radius: Theme.radius === 0 ? 0 : card.layoutId === "orbs" || card.layoutId === "tiles" && lit ? Math.min(width, height) / 2 : card.layoutId === "rows" ? 2 : 4
                    color: lit ? Theme.accent : ["sound", "screen"].includes(modelData) ? Theme.text : Theme.fillActive
                }
            }
        }
    }
    Column {
        id: words
        anchors { left: parent.left; right: parent.right; margins: Theme.spaceM }
        y: drawing.y + drawing.height + Theme.spaceS
        spacing: 2
        Row {
            spacing: Theme.spaceXs + 2
            Text { text: card.it.name; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold } }
            Text { visible: card.chosen; anchors.verticalCenter: parent.verticalCenter; text: "\u{F012C}"; color: Theme.accent; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
        }
        Text { width: parent.width; text: card.it.about; wrapMode: Text.Wrap; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.choose(); Accessible.ignored: true }
}
