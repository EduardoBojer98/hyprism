import QtQuick

// Control Center building block (cards): a round switch with its name under it, and what it is doing when there is room
// (`status`). The disc switches it; with a list, the name and its small chevron open that (right-click and Enter too).
Item {
    id: r
    property var host: null      // the panel's PanelState, for the tooltip
    property string glyph
    property string label
    property string status       // written under the name
    property string tip
    property int size: Theme.ccWell + 14
    property bool raised: false  // it stands on a card, so the resting disc is a step lighter
    property bool active: false
    property bool expandable: false
    property bool isExpanded: false
    signal toggled()
    signal expand()

    implicitHeight: col.implicitHeight
    activeFocusOnTab: true   // keyboard: Space switches it, Enter opens its list
    Keys.onSpacePressed: toggled()
    Keys.onReturnPressed: expandable ? expand() : toggled()

    FocusRing { radius: Theme.radius > 0 ? Theme.radiusLarge : 0 }

    Column {
        id: col
        width: parent.width
        spacing: Theme.spaceXs + 1
        Rectangle {
            id: disc
            anchors.horizontalCenter: parent.horizontalCenter
            width: r.size; height: r.size
            radius: Theme.radius > 0 ? height / 2 : 0
            color: r.active ? (discArea.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
                 : discArea.containsMouse ? Theme.fillActive : r.raised ? Theme.fillHover : Theme.fill
            scale: discArea.pressed && Theme.moves ? 0.92 : 1
            Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.easing } }
            Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
            Text {
                anchors.centerIn: parent
                text: r.glyph
                color: r.active ? Theme.accentText : Theme.text
                font { family: Theme.iconFont; pixelSize: Math.round(r.size * 0.42) }
                Behavior on color { ColorAnimation { duration: Theme.anim } }
            }
            MouseArea {
                id: discArea
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: containsMouse && r.tip !== "" ? r.host?.hint(disc, r.tip) : r.host?.unhint(disc)
                onClicked: mouse => mouse.button === Qt.RightButton && r.expandable ? r.expand() : r.toggled()
                Accessible.role: Accessible.Button
                Accessible.name: r.label
                Accessible.description: r.status || r.tip
                Accessible.onPressAction: r.toggled()
            }
        }
        Item {
            width: parent.width
            implicitHeight: words.implicitHeight
            Column {
                id: words
                width: parent.width
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 2
                    Text {
                        width: Math.min(implicitWidth, r.width - (r.expandable ? 14 : 0))
                        text: r.label
                        elide: Text.ElideRight
                        color: r.status !== "" || r.active || wordArea.containsMouse ? Theme.text : Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: r.status !== "" ? Font.DemiBold : Font.Medium }
                    }
                    Chevron {
                        visible: r.expandable
                        anchors.verticalCenter: parent.verticalCenter
                        open: r.isExpanded; size: 12
                        color: r.isExpanded ? Theme.accent : wordArea.containsMouse ? Theme.text : Theme.muted
                    }
                }
                Text {
                    visible: r.status !== ""
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: r.status
                    elide: Text.ElideRight
                    color: Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontCaption - 1 }
                }
            }
            MouseArea {
                id: wordArea
                anchors { fill: parent; margins: -2 }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: r.expandable ? r.expand() : r.toggled()
                Accessible.role: Accessible.Button
                Accessible.name: r.expandable ? "Options for " + r.label : r.label
                Accessible.onPressAction: r.expandable ? r.expand() : r.toggled()
            }
        }
    }
}
