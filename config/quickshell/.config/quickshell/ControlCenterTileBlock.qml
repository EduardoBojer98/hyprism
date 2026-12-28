import Quickshell
import Quickshell.Widgets
import QtQuick

// A switch or button block of the Control Center: one cell shows its icon, a wider one its name and what it is doing too.
// The icon switches it; the name opens its list when it has one, else it switches too. Right-click opens the list anywhere.
// Keyboard: Space switches, Enter opens the list.
Rectangle {
    id: tile
    property var host: null      // the panel's PanelState
    required property string blockId
    required property var it     // ControlCenter.info(blockId)
    property bool wide: false    // two cells or more
    property bool full: false    // a whole row
    property bool square: false  // two cells or more both ways: the icon on top, the name under it
    readonly property int inset: Theme.spaceM
    readonly property string layout: ControlCenter.layout
    readonly property bool active: ControlCenter.isOn(blockId)
    readonly property bool expandable: (it.list ?? "") !== ""
    readonly property bool isExpanded: expandable && host?.expanded === it.list
    readonly property bool lit: active && (!wide || layout === "tiles") && layout !== "rows"   // the whole block shows that it is on
    readonly property bool disc: wide && (layout === "orbs" || layout === "shelf")            // the icon has a ground of its own
    readonly property color ink: lit ? Theme.accentText : Theme.text
    readonly property bool tight: wide && !full && layout !== "rows"   // two cells: the arrow goes on the second line, the name needs the width

    function toggle() { if (it.kind === "tile" && blockId === "screen") expand(); else ControlCenter.activate(blockId) }
    function expand() { if (expandable) host?.toggleExpanded(it.list); else toggle() }

    color: lit ? (bodyArea.containsMouse || iconArea.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
         : bodyArea.containsMouse || isExpanded || !wide && iconArea.containsMouse ? Theme.fillHover : Theme.fill
    Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    scale: (bodyArea.pressed || !wide && iconArea.pressed) && Theme.moves ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

    activeFocusOnTab: true
    Keys.onSpacePressed: toggle()
    Keys.onReturnPressed: expand()
    FocusRing {}
    Accessible.role: it.action ? Accessible.Button : Accessible.CheckBox
    Accessible.name: it.label
    Accessible.description: it.status || it.hint || ""
    Accessible.checkable: !it.action
    Accessible.checked: active
    Accessible.focusable: true
    Accessible.onPressAction: toggle()

    MouseArea {   // the name, and all the room beside it
        id: bodyArea
        anchors.fill: parent
        enabled: tile.wide
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        Accessible.ignored: true
        onClicked: tile.expand()
    }
    Rectangle {
        id: well
        readonly property int size: tile.disc ? Math.min(tile.height - Theme.spaceS * 2, Theme.ccWell + (tile.tight ? 8 : 16)) : tile.square ? Theme.ccWell : tile.height
        x: tile.square ? (tile.disc ? tile.inset : Theme.spaceXs) : tile.disc ? (tile.height - size) / 2 : 0
        y: tile.square ? x : (tile.height - height) / 2
        width: tile.wide ? size : tile.width; height: size
        radius: tile.layout === "orbs" ? (Theme.radius > 0 ? height / 2 : 0) : Theme.radiusSmall
        color: !tile.disc ? "transparent" : tile.active ? (iconArea.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : iconArea.containsMouse ? Theme.fillActive : Theme.fillHover
        Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.easing } }
        CenteredGlyph {
            visible: !tile.it.icon
            text: tile.it.glyph
            color: tile.disc && tile.active ? Theme.accentText : tile.lit ? Theme.accentText : tile.active ? Theme.accent : Theme.text
            size: tile.wide ? Theme.glyphL : Theme.glyphL + 2
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }
        IconImage {
            visible: !!tile.it.icon
            anchors.centerIn: parent
            implicitSize: Theme.iconMedium + 2
            source: tile.it.icon ? Quickshell.iconPath(tile.it.icon, "application-x-executable") : ""
        }
        MouseArea {
            id: iconArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            Accessible.ignored: true
            readonly property string tip: tile.wide ? tile.it.hint ?? "" : tile.it.label + (tile.it.status ? ": " + tile.it.status : "")
            onContainsMouseChanged: containsMouse && tip !== "" ? tile.host?.hint(well, tip) : tile.host?.unhint(well)
            onClicked: m => m.button === Qt.RightButton ? tile.expand() : tile.toggle()
        }
    }
    Item {
        id: words
        visible: tile.wide
        readonly property bool inline: tile.layout === "rows"   // the state beside the name, not under it
        x: tile.square ? tile.inset : well.x + well.width + (tile.disc ? Theme.spaceXs + 2 : 0)
        y: tile.square ? tile.height - height - tile.inset : (tile.height - height) / 2
        width: tile.width - x - (tile.square ? tile.inset : tail.room)
        height: inline ? name.implicitHeight : name.implicitHeight + (state_.visible || more.visible ? state_.implicitHeight : 0)
        Text {
            id: name
            width: words.inline && tile.full ? Math.min(implicitWidth, parent.width * 0.6) : parent.width
            text: Tr.t(tile.it.label)
            elide: Text.ElideRight
            color: tile.ink
            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
        }
        Text {
            id: state_
            visible: text !== "" && (!words.inline || tile.full)
            x: words.inline ? name.width + Theme.spaceS : 0
            y: words.inline ? (parent.height - height) / 2 : name.implicitHeight
            width: parent.width - x - (more.visible ? more.width + 3 : 0)
            horizontalAlignment: words.inline ? Text.AlignRight : Text.AlignLeft
            text: Tr.t(tile.it.status ?? "")
            elide: Text.ElideRight
            color: tile.lit ? Qt.alpha(Theme.accentText, 0.82) : Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
        Chevron {
            id: more
            visible: tile.tight && tile.expandable
            size: 14
            x: Math.min(state_.visible ? state_.implicitWidth + 3 : 0, parent.width - width)
            y: state_.y + (state_.implicitHeight - height) / 2
            open: tile.isExpanded
            rotation: ControlCenter.opens === "side" ? -90 : open ? 180 : 0
            color: tile.lit ? Theme.accentText : open ? Theme.accent : Theme.subtext
        }
    }
    Row {
        id: tail
        // counted, not read from its width: a Row keeps its old width when its last part goes while the panel is closed
        readonly property bool hasSwitch: tile.layout === "rows" && tile.full && !tile.it.action
        readonly property bool hasArrow: tile.expandable && !tile.tight
        readonly property real room: (tile.tight ? Theme.spaceS : Theme.spaceM) + (hasSwitch ? toggle.width + Theme.spaceS : 0) + (hasArrow ? arrowEnd.width + Theme.spaceS : 0)
        anchors { right: parent.right; rightMargin: tile.wide ? Theme.spaceS + 2 : 0; verticalCenter: parent.verticalCenter }
        spacing: Theme.spaceS
        visible: tile.wide
        Toggle {
            id: toggle
            visible: tail.hasSwitch
            anchors.verticalCenter: parent.verticalCenter
            activeFocusOnTab: false   // the row itself takes Space
            checked: tile.active
            accessibleName: tile.it.label
            onToggled: tile.toggle()
        }
        Chevron {
            id: arrowEnd
            visible: tail.hasArrow
            anchors.verticalCenter: parent.verticalCenter
            open: tile.isExpanded
            rotation: ControlCenter.opens === "side" ? -90 : open ? 180 : 0
            color: tile.lit ? Theme.accentText : open ? Theme.accent : Theme.subtext
        }
    }
    Rectangle {   // one cell with a list: a small arrow in its corner opens it
        visible: !tile.wide && tile.expandable && tile.enabled
        anchors { right: parent.right; bottom: parent.bottom; margins: -2 }
        width: 22; height: 22; radius: 11
        color: arrow.containsMouse ? Theme.raised : Theme.islandGround
        Chevron { anchors.centerIn: parent; size: 14; open: tile.isExpanded; color: Theme.text }
        MouseArea {
            id: arrow
            anchors { fill: parent; margins: -2 }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.expand()
            Accessible.role: Accessible.Button
            Accessible.name: "Open " + tile.it.label
            Accessible.onPressAction: tile.expand()
        }
    }
}
