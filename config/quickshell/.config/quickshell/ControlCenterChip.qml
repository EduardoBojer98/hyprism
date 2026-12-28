import Quickshell
import Quickshell.Widgets
import QtQuick

// A block that is not on the Control Center: a click adds it. In the panel's own editing and on its Settings page.
Rectangle {
    id: chip
    required property string blockId
    readonly property var it: ControlCenter.info(blockId)
    signal added()
    function add() { added(); ControlCenter.add(blockId) }   // told first: adding takes this chip away

    implicitWidth: Math.min(words.implicitWidth + Theme.spaceM * 2, 240)
    implicitHeight: Math.max(30, Theme.hit)
    radius: Theme.radius === 0 ? 0 : height / 2
    color: area.containsMouse ? Theme.fillHover : Theme.fill
    border { width: 1; color: Theme.stroke }
    activeFocusOnTab: true
    Keys.onSpacePressed: add()
    Keys.onReturnPressed: add()
    FocusRing {}
    Accessible.role: Accessible.Button
    Accessible.name: "Add " + it.label
    Accessible.description: it.hint ?? ""
    Accessible.focusable: true
    Accessible.onPressAction: add()

    Row {
        id: words
        anchors.centerIn: parent
        spacing: Theme.spaceXs + 2
        Text { visible: !chip.it.icon; anchors.verticalCenter: parent.verticalCenter; text: chip.it.glyph; color: Theme.accent; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
        IconImage { visible: !!chip.it.icon; anchors.verticalCenter: parent.verticalCenter; implicitSize: Theme.glyph + 2; source: chip.it.icon ? Quickshell.iconPath(chip.it.icon, "application-x-executable") : "" }
        Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 180); elide: Text.ElideRight; text: Tr.t(chip.it.label); color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.add(); Accessible.ignored: true }
}
