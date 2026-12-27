import QtQuick
import QtQuick.Layouts

// The power mode picker of a flyout: all modes in view with their speedometer, one click picks.
// Keyboard: Tab to it, Left / Right picks the one beside.
Item {
    id: modes
    property var options: []   // [{ glyph, name }]
    property int current: -1
    property string accessibleName: ""
    signal picked(int index)

    Layout.fillWidth: true
    implicitHeight: Theme.ccTile
    activeFocusOnTab: true
    function step(d) { const i = Math.max(0, Math.min(options.length - 1, Math.max(0, current) + d)); if (i !== current) picked(i) }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    FocusRing {}
    Accessible.role: Accessible.RadioButton
    Accessible.name: accessibleName
    Accessible.description: options[current]?.name ?? ""
    Accessible.focusable: true

    Row {
        id: row
        anchors.fill: parent
        spacing: Theme.spaceXs
        Repeater {
            model: modes.options
            Rectangle {
                id: opt
                required property var modelData
                required property int index
                readonly property bool on: modes.current === index
                readonly property color ink: on ? Theme.ccOnText : optArea.containsMouse ? Theme.text : Theme.subtext
                width: (row.width - row.spacing * (modes.options.length - 1)) / Math.max(1, modes.options.length)
                height: row.height
                radius: Theme.radiusLarge
                color: on ? (optArea.containsMouse ? Theme.ccTileOnHover : Theme.ccTileOn) : optArea.containsMouse ? Theme.fillHover : Theme.fill
                scale: optArea.pressed ? Theme.pressScale : 1
                Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.easing } }
                Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

                Column {   // the speedometer over its name
                    anchors.centerIn: parent
                    width: parent.width - Theme.spaceXs * 2
                    spacing: 2
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: opt.modelData.glyph
                        color: opt.on ? Theme.ccIconOn : opt.ink
                        font { family: Theme.iconFont; pixelSize: Theme.glyphL }
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: opt.modelData.name
                        color: opt.ink
                        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
                    }
                }
                MouseArea {
                    id: optArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modes.picked(opt.index)
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: opt.modelData.name
                    Accessible.checkable: true
                    Accessible.checked: opt.on
                    Accessible.onPressAction: modes.picked(opt.index)
                }
            }
        }
    }
}
