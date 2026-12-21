import QtQuick

// The Control Center's one tooltip, drawn above the scroll area (as a child of the item the panel sits in) so it is never clipped.
Rectangle {   // the shared tooltip (ControlCenter.hint), kept inside the panel's edges
    id: hintBox
    readonly property var at: ControlCenter.view.hintItem ? ControlCenter.view.hintItem.mapToItem(hintBox.parent, 0, 0) : Qt.point(0, 0)
    readonly property bool fitsBelow: at.y + (ControlCenter.view.hintItem?.height ?? 0) + 6 + height <= hintBox.parent.height - 4
    z: 100
    opacity: ControlCenter.view.hintItem ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
    width: Math.min(hintLabel.implicitWidth + Theme.spaceM * 2, hintBox.parent.width - 8)
    height: hintLabel.implicitHeight + Theme.spaceS
    x: Math.max(4, Math.min(at.x + (ControlCenter.view.hintItem?.width ?? 0) / 2 - width / 2, hintBox.parent.width - width - 4))
    y: fitsBelow ? at.y + (ControlCenter.view.hintItem?.height ?? 0) + 6 : at.y - height - 6
    radius: Theme.radiusSmall - 2
    color: Theme.menu
    border { color: Theme.stroke; width: 1 }
    Text {
        id: hintLabel
        anchors.centerIn: parent
        width: Math.min(implicitWidth, hintBox.parent.width - 8 - Theme.spaceM * 2)
        text: ControlCenter.view.hintText
        elide: Text.ElideRight
        color: Theme.text
        font { family: ControlCenter.textFont; pixelSize: Theme.fontCaption }
    }
}
