import Quickshell.Widgets
import QtQuick

// Control Center building block (cards): an upright slider you push up and down, its value on top and its icon at the
// foot. Dragging works from anywhere on it. A plain click on the icon mutes (with a `hint`), one on the value opens its
// list (`expandable`), anywhere else it jumps there. The wheel and Up / Down (Tab to it) step by 5 %.
ClippingRectangle {
    id: tall
    property var host: null          // the panel's PanelState, for the tooltip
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
    readonly property int zone: Theme.ccWell + Theme.spaceXs   // how tall the icon's and the value's own ends are

    radius: Theme.radius > 0 ? Theme.radiusLarge + 6 : 0
    color: area.containsMouse ? Theme.fillActive : Theme.fillHover

    function step(d) { moved(Math.max(0, Math.min(1, v + d))) }
    activeFocusOnTab: true
    Keys.onUpPressed: step(0.05)
    Keys.onDownPressed: step(-0.05)
    Keys.onReturnPressed: if (expandable) expand()
    Keys.onSpacePressed: if (hint !== "") iconClicked()
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Accessible.description: Math.round(v * 100) + "%"
    Accessible.focusable: true

    Rectangle {
        id: level
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: tall.height * tall.v
        color: Theme.text
        Behavior on height { enabled: Theme.moves && !area.pressed; NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
    }
    // the value and the icon twice, cut at the level: in the panel's colour on it, in the ink above it
    Repeater {
        model: [true, false]
        Item {
            id: layer
            required property bool modelData
            readonly property color ink: modelData ? Theme.islandGround : Theme.text
            width: tall.width
            y: modelData ? tall.height - level.height : 0
            height: modelData ? level.height : tall.height - level.height
            clip: true
            Item {
                y: -layer.y
                width: tall.width; height: tall.height
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: tall.zone
                    spacing: 1
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tall.v === 0 && tall.hint !== "" ? "Muted" : Math.round(tall.v * 100)
                        color: layer.ink
                        font { family: Theme.font; pixelSize: tall.v === 0 && tall.hint !== "" ? Theme.fontCaption : Theme.fontLabel; weight: Font.DemiBold; features: { "tnum": 1 } }
                    }
                    Chevron { visible: tall.expandable; anchors.verticalCenter: parent.verticalCenter; open: tall.isExpanded; size: 13; color: layer.ink }
                }
                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                    height: tall.zone
                    verticalAlignment: Text.AlignVCenter
                    text: tall.icon
                    color: layer.ink
                    font { family: Theme.iconFont; pixelSize: Theme.glyphL + 2 }
                }
            }
        }
    }
    MouseArea {
        id: area
        property real from: 0
        property bool drags: false
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        Accessible.ignored: true
        readonly property bool onIcon: mouseY > height - tall.zone && tall.hint !== ""
        readonly property bool onValue: mouseY < tall.zone && tall.expandable
        readonly property string tip: !containsMouse || pressed ? "" : onIcon ? tall.hint : onValue && !tall.isExpanded ? tall.label + ": devices and more" : ""
        onTipChanged: tip !== "" ? tall.host?.hint(tall, tip) : tall.host?.unhint(tall)
        function set(y) { tall.moved(Math.max(0, Math.min(1, 1 - y / height))) }
        onPressed: mouse => { from = mouse.y; drags = !onIcon && !onValue; if (drags) set(mouse.y) }
        onPositionChanged: mouse => { if (!pressed) return; if (Math.abs(mouse.y - from) > 6) drags = true; if (drags) set(mouse.y) }
        onReleased: mouse => { if (!drags && containsMouse) from > height / 2 ? tall.iconClicked() : tall.expand() }
        onWheel: wheel => tall.step(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
    }
    Rectangle {   // the keyboard's ring, inside: the slider clips what is outside it
        visible: tall.activeFocus
        anchors { fill: parent; margins: 2 }
        radius: Math.max(0, tall.radius - 2)
        color: "transparent"
        border { width: 2; color: Theme.accent }
    }
}
