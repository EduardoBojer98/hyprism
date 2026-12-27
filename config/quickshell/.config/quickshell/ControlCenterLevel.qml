import Quickshell.Widgets
import QtQuick

// A slider block of the Control Center, upright or lying, dragged from anywhere on it. A plain click on its icon mutes (with
// a `hint`), one at its other end opens its list (`expandable`). The wheel and the arrow keys (Tab to it) step by 5 %.
// look: "fill"  the block itself fills up       "track"  an accent track with a bar for a handle (Tiles, lying)
//       "line"  a thin line between the icon and the value (Rows)
ClippingRectangle {
    id: lvl
    property var host: null          // the panel's PanelState, for the tooltip
    property string look: "fill"
    property bool upright: height > width
    property string label
    property string icon
    property string hint             // what a click on the icon does ("Mute")
    property real value: 0
    property bool expandable: false
    property bool isExpanded: false
    signal moved(real value)
    signal iconClicked()
    signal expand()
    readonly property real v: Math.max(0, Math.min(1, value))
    readonly property int zone: Math.min(Theme.ccWell + Theme.spaceS, upright ? height / 3 : height)   // the icon's and the list's own ends
    readonly property string said: v === 0 && hint !== "" ? "Muted" : Math.round(v * 100)
    // where 0 and 100 % are, along it
    readonly property real from: look === "track" ? zone : look === "line" ? zone + Theme.spaceXs : 0
    readonly property real to: upright ? height : look === "track" ? width - (expandable ? zone : 0) : look === "line" ? width - zone - Theme.spaceXl - Theme.spaceM : width

    color: look === "track" ? "transparent" : look === "line" ? (area.containsMouse ? Theme.fillHover : Theme.fill) : area.containsMouse ? Theme.fillActive : Theme.fillHover

    function step(d) { moved(Math.max(0, Math.min(1, v + d))) }
    activeFocusOnTab: true
    Keys.onUpPressed: step(0.05)
    Keys.onDownPressed: step(-0.05)
    Keys.onRightPressed: step(0.05)
    Keys.onLeftPressed: step(-0.05)
    Keys.onReturnPressed: if (expandable) expand()
    Keys.onSpacePressed: if (hint !== "") iconClicked()
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Accessible.description: Math.round(v * 100) + "%"
    Accessible.focusable: true

    property real level: from + (to - from) * v   // in pixels; it glides, but not under the finger
    Behavior on level { enabled: Theme.moves && !area.pressed; NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

    // ---- fill: the words twice, cut at the level, in the panel's colour on it and in the ink beyond it
    Rectangle {
        visible: lvl.look === "fill"
        y: lvl.upright ? parent.height - height : 0
        width: lvl.upright ? parent.width : lvl.level; height: lvl.upright ? lvl.level : parent.height
        color: Theme.text
    }
    Repeater {
        model: lvl.look === "fill" ? [true, false] : []
        Item {
            id: layer
            required property bool modelData   // on the level
            readonly property color ink: modelData ? Theme.islandGround : Theme.text
            x: !lvl.upright && !modelData ? lvl.level : 0
            y: lvl.upright && modelData ? lvl.height - lvl.level : 0
            width: lvl.upright ? lvl.width : modelData ? lvl.level : lvl.width - lvl.level
            height: !lvl.upright ? lvl.height : modelData ? lvl.level : lvl.height - lvl.level
            clip: true
            Item {
                x: -layer.x; y: -layer.y
                width: lvl.width; height: lvl.height
                Text {
                    x: lvl.upright ? 0 : Theme.spaceXs; y: lvl.upright ? lvl.height - lvl.zone : 0
                    width: lvl.upright ? parent.width : lvl.zone; height: lvl.upright ? lvl.zone : parent.height
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    text: lvl.icon
                    color: layer.ink
                    font { family: Theme.iconFont; pixelSize: Theme.glyphL + 2 }
                }
                Row {
                    x: lvl.upright ? (parent.width - width) / 2 : parent.width - width - Theme.spaceM
                    height: lvl.upright ? lvl.zone + Theme.spaceXs : parent.height
                    spacing: 1
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: lvl.said
                        color: layer.ink
                        font { family: Theme.font; pixelSize: lvl.said === "Muted" ? Theme.fontCaption : Theme.fontLabel; weight: Font.DemiBold; features: { "tnum": 1 } }
                    }
                    Chevron { visible: lvl.expandable; anchors.verticalCenter: parent.verticalCenter; open: lvl.isExpanded; size: 14; color: layer.ink }
                }
            }
        }
    }

    // ---- track
    Item {
        visible: lvl.look === "track"
        anchors.fill: parent
        Rectangle { y: Theme.spaceS; width: lvl.width; height: parent.height - y * 2; radius: Theme.radiusSmall + 4; color: area.containsMouse ? Theme.fillHover : Theme.fill }
        Rectangle { y: Theme.spaceS; width: Math.max(lvl.zone, lvl.level) - 7; height: parent.height - y * 2; radius: Theme.radiusSmall + 4; color: Theme.accent
            Text { width: lvl.zone; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: lvl.icon; color: Theme.accentText; font { family: Theme.iconFont; pixelSize: Theme.glyphL } } }
        Rectangle { x: lvl.level - 3; width: 4; height: parent.height; radius: 2; color: Theme.text }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: lvl.to - width - Theme.spaceS
            visible: x > lvl.level + Theme.spaceS   // steps aside for the handle
            text: lvl.said
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; features: { "tnum": 1 } }
        }
    }
    // ---- line
    Item {
        visible: lvl.look === "line"
        anchors.fill: parent
        Text { width: lvl.zone; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: lvl.icon; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
        Rectangle { x: lvl.from; width: lvl.to - lvl.from; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter; color: Theme.fillActive
            Rectangle { width: lvl.level - lvl.from; height: parent.height; radius: 3; color: Theme.accent } }
        Rectangle { x: lvl.level - width / 2; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8; color: Theme.text; scale: area.pressed ? 1.15 : 1 }
        Text { x: lvl.to + Theme.spaceS; width: lvl.width - lvl.zone - x; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: Math.round(lvl.v * 100); color: Theme.subtext
               font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; features: { "tnum": 1 } } }
    }
    Chevron {
        visible: lvl.look !== "fill" && lvl.expandable
        x: parent.width - lvl.zone + (lvl.zone - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        open: lvl.isExpanded
    }

    MouseArea {
        id: area
        property real start: 0
        property bool drags: false
        property string end: ""       // where the press began: "icon", "list" or ""
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        Accessible.ignored: true
        function along(m) { return lvl.upright ? height - m.y : m.x }
        function endAt(p) { return p < lvl.zone && lvl.hint !== "" ? "icon" : p > (lvl.upright ? height : width) - lvl.zone && lvl.expandable ? "list" : "" }
        readonly property string over: endAt(lvl.upright ? height - mouseY : mouseX)
        readonly property string tip: !containsMouse || pressed ? "" : over === "icon" ? lvl.hint : over === "list" && !lvl.isExpanded ? lvl.label + ": more" : ""
        onTipChanged: tip !== "" ? lvl.host?.hint(lvl, tip) : lvl.host?.unhint(lvl)
        function set(p) { lvl.moved(Math.max(0, Math.min(1, (p - lvl.from) / Math.max(1, lvl.to - lvl.from)))) }
        onPressed: m => { start = along(m); end = endAt(start); drags = end === ""; if (drags) set(start) }
        onPositionChanged: m => { if (!pressed) return; if (Math.abs(along(m) - start) > 6) drags = true; if (drags) set(along(m)) }
        onReleased: { if (!drags && containsMouse) end === "icon" ? lvl.iconClicked() : lvl.expand() }
        onWheel: w => lvl.step(w.angleDelta.y > 0 ? 0.05 : -0.05)
    }
    Rectangle {   // the keyboard's ring, inside: the slider clips what is outside it
        visible: lvl.activeFocus
        anchors { fill: parent; margins: 2 }
        radius: Math.max(0, lvl.radius - 2)
        color: "transparent"
        border { width: 2; color: Theme.accent }
    }
}
