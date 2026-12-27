import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A slider in a list or a flyout: a fat pill with its icon (click it to mute when there is a hint), its name and its value
// inside the track. The whole row grabs it; the wheel and Left / Right (Tab to it) step by 5 %.
Item {
    id: bar
    readonly property Item slider: bar   // for ControlCenterBarWords, whose own property is called `bar` too
    property real value: 0
    property string icon
    property string hint
    property string label            // what it changes, written in the track ("Speakers", "Brightness")
    property var host: null          // the panel's PanelState, for tooltips
    signal moved(real value)
    signal iconClicked()
    readonly property real v: Math.max(0, Math.min(1, value))
    readonly property int trackH: Theme.ccWell + 6
    readonly property bool filled: v > 0   // muted or at nothing: no fill, so it can't pass for a low level
    readonly property color wellInk: filled ? Theme.islandGround : Theme.text
    readonly property real pad: trackH / 2   // the track's rounded end: the handle's centre stops this far in

    Layout.fillWidth: true
    implicitHeight: Math.max(Theme.ccSlider, trackH)
    activeFocusOnTab: true
    Keys.onLeftPressed: bar.moved(Math.max(0, bar.v - 0.05))
    Keys.onRightPressed: bar.moved(Math.min(1, bar.v + 0.05))
    Accessible.role: Accessible.Slider
    Accessible.name: bar.label || bar.hint || "Level"
    Accessible.description: Math.round(bar.v * 100) + "%"
    Accessible.focusable: true

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: bar.trackH
        radius: Theme.radius > 0 ? height / 2 : 0
        color: Theme.fillActive
        // the words twice, cut where the fill ends: in the fill's ink before it, in the track's after it
        readonly property real edge: bar.filled ? (width - bar.pad * 2) * bar.v + bar.pad * 2 : 0
        Rectangle { visible: bar.filled; width: track.edge; height: parent.height; radius: parent.radius; color: Theme.text }
        Item {
            width: track.edge; height: parent.height
            clip: true
            ControlCenterBarWords { bar: bar.slider; width: track.width; ink: Theme.islandGround; dim: Theme.islandGround }
        }
        Item {
            x: track.edge; width: track.width - x; height: parent.height
            clip: true
            ControlCenterBarWords { bar: bar.slider; x: -track.edge; width: track.width; ink: Theme.text; dim: Theme.subtext }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        Accessible.ignored: true
        function set(x) { bar.moved(Math.max(0, Math.min(1, (x - bar.pad) / (width - bar.pad * 2)))) }
        onPressed: mouse => set(mouse.x)
        onPositionChanged: mouse => { if (pressed) set(mouse.x) }
        onWheel: wheel => bar.moved(Math.max(0, Math.min(1, bar.v + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
    Rectangle {   // the icon: mutes when the slider has a hint, else it only names the slider
        id: well
        anchors { left: parent.left; leftMargin: 3; verticalCenter: parent.verticalCenter }
        width: Theme.ccWell; height: Theme.ccWell
        radius: Theme.radius > 0 ? height / 2 : 0
        color: wellArea.pressed ? Qt.alpha(bar.wellInk, 0.24) : wellArea.containsMouse ? Qt.alpha(bar.wellInk, 0.14) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Text { anchors.centerIn: parent; text: bar.icon; color: bar.wellInk; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
        MouseArea {
            id: wellArea
            anchors.fill: parent
            enabled: bar.hint !== ""
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: bar.hint
            Accessible.onPressAction: bar.iconClicked()
            onContainsMouseChanged: containsMouse ? bar.host?.hint(well, bar.hint) : bar.host?.unhint(well)
            onClicked: bar.iconClicked()
        }
    }
    FocusRing { radius: Theme.radiusSmall + 3 }
}
