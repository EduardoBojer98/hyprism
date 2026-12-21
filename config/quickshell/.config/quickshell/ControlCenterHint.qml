import QtQuick

// The Control Center's one tooltip, drawn above the scroll area (as a child of the item the panel sits in) so it is never clipped.
Rectangle {   // the shared tooltip (ControlCenter.hint), kept inside the panel's edges
    id: hintBox
    // where the hovered item is now: re-read every frame while shown, because mapToItem() does not notify when the panel
    // grows, a part slides in, the list above folds or the body scrolls, so a one-off binding left the tip behind
    property point at: Qt.point(0, 0)
    FrameAnimation { running: hintBox.visible; onTriggered: if (ControlCenter.view.hintItem) hintBox.at = ControlCenter.view.hintItem.mapToItem(hintBox.parent, 0, 0) }
    // like every other tooltip it waits for the pointer to rest (Theme.hoverDelay), so crossing the panel shows none
    property bool rested: false
    // once one shows, moving on to the next tile within Theme.hoverGrace shows its tip at once (no new wait)
    Timer { id: wait; interval: Theme.hoverDelay; onTriggered: hintBox.rested = true }
    Timer { id: grace; interval: Theme.hoverGrace; onTriggered: hintBox.rested = false }
    Connections {
        target: ControlCenter.view
        function onHintItemChanged() {
            if (ControlCenter.view.hintItem) { grace.stop(); if (!hintBox.rested) wait.restart() }
            else { wait.stop(); grace.restart() }
        }
    }
    readonly property bool fitsBelow: at.y + (ControlCenter.view.hintItem?.height ?? 0) + 6 + height <= hintBox.parent.height - 4
    z: 100
    opacity: ControlCenter.view.hintItem && rested ? 1 : 0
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
