import QtQuick
import QtQuick.Layouts

// One piece of a panel that arrives in turn when the panel opens, the way the island's views do (IslandPart:
// a fade and a short rise, `order` × Theme.islandStagger late; leaving at once). It keeps its room while
// invisible, so the panel's size is set from the first frame and nothing below it jumps. A part with nothing in it
// (all its sections hidden) takes no room, so the panel's spacing leaves no gap for it.
//   PanelPart { shown: popup.open; order: 1; ColumnLayout { width: parent.width; … } }
IslandPart {
    visible: implicitHeight > 0
    Layout.fillWidth: true
    implicitWidth: childrenRect.width
    implicitHeight: childrenRect.height
}
