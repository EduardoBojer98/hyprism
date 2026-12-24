import QtQuick

// Launcher part: one quick action on the home view, as a tile: its glyph (and a toggle's state) over its name;
// `at` is its keyboard index.
Rectangle {
    id: chip
    property var item
    property int at
    readonly property bool current: Launcher.homeIndex === at
    height: Math.max(Theme.hit, Theme.rowHeight * 2 - Theme.spaceXs)
    radius: Launcher.corner === 0 ? 0 : Theme.radiusSmall
    color: area.containsMouse && !current ? Theme.fillHover : Theme.fill
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    LauncherSelection { on: chip.current; radius: chip.radius; wash: true }
    Text {
        id: glyph
        anchors { left: parent.left; top: parent.top; margins: Theme.spaceS + 2 }
        text: chip.item.glyph ?? ""
        color: Theme.accent
        font { family: Theme.iconFont; pixelSize: Theme.glyphL }
    }
    Text {   // a toggle's state (Caffeine: Off)
        visible: text !== "" && text.length <= 12
        anchors { right: parent.right; rightMargin: Theme.spaceS + 2; verticalCenter: glyph.verticalCenter }
        text: chip.item.subtitle ?? ""
        color: Theme.subtext
        font { family: Launcher.rowFont; pixelSize: Theme.fontCaption }
    }
    Text {
        id: name
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceS + 2; bottomMargin: Theme.spaceS }
        text: chip.item.title
        elide: Text.ElideRight
        color: Theme.text
        font { family: Launcher.rowFont; pixelSize: Theme.fontLabel; weight: Font.Medium }
    }
    ToolTipText { shown: area.containsMouse && name.truncated; text: chip.item.title }
    MouseArea { id: area; Accessible.role: Accessible.Button; Accessible.name: chip.item.title; Accessible.onPressAction: Launcher.activate(chip.item); anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: Launcher.homeIndex = chip.at; onClicked: Launcher.activate(chip.item) }
}
