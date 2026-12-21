import QtQuick
import QtQuick.Layouts

// The power menu's contents, one line of round buttons: PowerMenu draws it in its card, and
// Settings > Power Menu draws it as a live preview with a stand-in `menu` and `enabled: false`.
// `menu` gives actions, selected, confirming, host, uptime, details, activate(i) and hide().
ColumnLayout {
    id: content
    property var menu
    property bool closable: true
    // keyboard: how many actions sit in one row
    readonly property int columns: menu.actions.length
    spacing: Theme.spaceL

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceM
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: "Power"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontHeading; weight: Font.Bold }
            }
            Text {
                Layout.fillWidth: true
                text: content.menu.host + (content.menu.uptime ? " · up " + content.menu.uptime : "")
                elide: Text.ElideRight
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontLabel }
            }
        }
        Rectangle {   // close
            visible: content.closable
            Layout.alignment: Qt.AlignTop
            width: 28; height: 28; radius: 14
            color: closeArea.containsMouse ? Theme.fillHover : Theme.fill
            Text { anchors.centerIn: parent; text: "\u{F0156}"; color: Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
            MouseArea { id: closeArea; Accessible.role: Accessible.Button; Accessible.name: "Close"; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: content.menu.hide() }
        }
    }

    // row: one line of round buttons, each named under it, the way a modern desktop asks
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Theme.spaceS
        spacing: Theme.spaceS
        Repeater {
            model: content.menu.actions
            Item {
                id: btn
                required property var modelData
                required property int index
                readonly property bool asking: content.menu.confirming === modelData.id
                readonly property bool lit: btnArea.containsMouse || content.menu.selected === index
                readonly property color tone: asking || modelData.danger ? Theme.error : Theme.accentLikeError ? Theme.text : Theme.accent
                Layout.fillWidth: true
                implicitHeight: disc.height + Theme.spaceS + btnLabel.implicitHeight + Theme.spaceXs
                Rectangle {
                    id: disc
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 60; height: 60; radius: Math.min(30, Theme.radiusLarge * 2)
                    color: btn.asking || btn.lit ? btn.tone : Theme.fill
                    border { width: 1; color: btn.lit || btn.asking ? "transparent" : Theme.stroke }
                    scale: btnArea.pressed ? Theme.pressScale : btn.lit ? 1.06 : 1
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }
                    Text {
                        anchors.centerIn: parent
                        text: btn.modelData.icon
                        color: btn.asking || btn.lit ? (btn.tone === Theme.text ? Theme.base : Theme.accentText) : btn.modelData.danger ? Theme.error : Theme.text
                        font { family: Theme.iconFont; pixelSize: Theme.glyphL + 4 }
                    }
                }
                Text {
                    id: btnLabel
                    anchors { top: disc.bottom; topMargin: Theme.spaceS; left: parent.left; right: parent.right }
                    horizontalAlignment: Text.AlignHCenter
                    text: btn.asking ? "Confirm?" : btn.modelData.label
                    elide: Text.ElideRight
                    color: btn.asking ? btn.tone : btn.lit ? Theme.text : Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontLabel; weight: btn.lit || btn.asking ? Font.DemiBold : Font.Medium }
                }
                MouseArea {
                    id: btnArea
                    Accessible.role: Accessible.Button
                    Accessible.name: btn.modelData.label
                    Accessible.onPressAction: content.menu.activate(btn.index)
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: content.menu.selected = btn.index
                    onClicked: content.menu.activate(btn.index)
                }
            }
        }
    }
}
