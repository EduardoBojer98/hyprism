import QtQuick
import "WidgetGrid.js" as Grid

// A ready-made panel in Settings > Widgets: its tiles drawn small in their colours, its name, and what it is for.
Rectangle {
    id: set
    required property var modelData           // Widgets.sets
    readonly property var grid: Grid.pack(modelData.items, Widgets.columns)
    readonly property int rows: Math.max(...Widgets.sets.map(s => Grid.pack(s.items, Widgets.columns).rows))   // the tallest, so the names line up
    readonly property bool on: JSON.stringify(modelData.items) === JSON.stringify(Widgets.saved)
    readonly property real step: Math.min((width - Theme.spaceL * 2) / 4, Theme.spaceXl - 2)
    function use() { if (!on) Widgets.save(modelData.items.slice()) }
    implicitHeight: words.y + words.height + Theme.spaceM
    radius: Theme.radius
    color: area.containsMouse ? Theme.fillHover : Theme.fill
    border { width: on ? 2 : 1; color: on ? Theme.accent : Theme.stroke }
    activeFocusOnTab: true
    Keys.onSpacePressed: use()
    Keys.onReturnPressed: use()
    FocusRing {}
    Accessible.role: Accessible.Button
    Accessible.name: modelData.name + ": " + modelData.about
    Accessible.focusable: true
    Accessible.onPressAction: use()
    Repeater {
        model: set.modelData.items
        Rectangle {
            id: tile
            required property string modelData
            readonly property string widget: Grid.idOf(modelData)
            readonly property var cell: set.grid.cells[widget]
            x: (set.width - set.step * 4) / 2 + cell.x * set.step; y: Theme.spaceM + cell.y * set.step
            width: cell.w * set.step - 3; height: cell.h * set.step - 3
            radius: Theme.radius === 0 ? 0 : 6
            color: Qt.alpha(Widgets.all[widget].tone, 0.34)
            Text { anchors.centerIn: parent; text: Widgets.all[tile.widget].glyph; color: Widgets.all[tile.widget].tone; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
        }
    }
    Column {
        id: words
        anchors { left: parent.left; right: parent.right; margins: Theme.spaceM }
        y: Theme.spaceM * 2 + set.rows * set.step
        WidgetLabel { width: parent.width; text: set.modelData.name + (set.on ? ", in use" : ""); font.weight: Font.DemiBold }
        WidgetLabel { width: parent.width; look: "caption"; text: set.modelData.about; wrapMode: Text.Wrap }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: set.use() }
}
