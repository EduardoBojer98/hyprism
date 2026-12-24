import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

// Notification design "cover": the text on the left, the app's icon on the right in a glow of its own colours, so each
// app is told apart before a word is read. A photo or an album cover fills that side instead and fades into the card.
Item {
    id: cover
    required property var of       // its NotificationCard
    readonly property int side: of.picture ? Math.round(width * 0.36) : of.critical || of.iconSrc !== "" ? Notifications.iconSize + of.pad * 2 : 0
    implicitHeight: Math.max(words.implicitHeight, of.picture ? Notifications.iconSize * 2 : Notifications.iconSize) + 2 * of.pad

    ClippingRectangle {
        anchors { fill: parent; margins: 1 }
        radius: Math.max(0, cover.of.radius - 1)
        color: "transparent"
        Item {   // the picture, or the icon blurred to its colours, fading out toward the text
            id: wash
            visible: !cover.of.critical && cover.of.iconSrc !== ""
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
            width: parent.width * (cover.of.picture ? 0.5 : 0.6)
            Image {
                id: art
                anchors.fill: parent
                visible: false
                source: cover.of.critical ? "" : cover.of.iconSrc
                sourceSize.width: 256
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Rectangle {
                id: fade
                anchors.fill: parent
                visible: false
                layer.enabled: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: "black" }
                }
            }
            MultiEffect {
                anchors.fill: parent
                source: art
                opacity: cover.of.picture ? 1 : Theme.light ? 0.4 : 0.5
                autoPaddingEnabled: false
                blurEnabled: !cover.of.picture
                blur: 1; blurMax: 64
                maskEnabled: true
                maskSource: fade
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
        }
        Rectangle {   // critical: the warning colour in the icon's place
            visible: cover.of.critical
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.35; color: "transparent" }
                GradientStop { position: 1; color: Qt.alpha(Theme.warning, 0.4) }
            }
        }
    }

    Item {
        visible: !cover.of.picture
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: cover.side
        opacity: cover.of.closeShown ? 0.25 : 1   // the × lands here
        IconImage { visible: !cover.of.critical && cover.of.iconSrc !== ""; anchors.centerIn: parent; implicitSize: Notifications.iconSize; source: cover.of.iconSrc }
        Text { visible: cover.of.critical; anchors.centerIn: parent; text: "\u{F0026}"; color: Theme.warning
               font { family: Theme.iconFont; pixelSize: Notifications.iconSize } }
    }

    ColumnLayout {
        id: words
        anchors { left: parent.left; leftMargin: cover.of.pad + Theme.spaceXs; right: parent.right; rightMargin: Math.max(cover.side, cover.of.pad); verticalCenter: parent.verticalCenter }
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceS
            NotificationSender { of: cover.of; visible: cover.of.missed; named: false; alert: false }
            NotificationLine { text: cover.of.app; visible: text !== ""; color: Theme.subtext; Layout.maximumWidth: words.width * 0.7
                               font { pixelSize: Notifications.fontMeta; weight: Font.DemiBold } }
            NotificationAge { of: cover.of; opacity: 1; Layout.fillWidth: true }
        }
        NotificationTitle { of: cover.of; Layout.fillWidth: true }
        NotificationBody { of: cover.of; Layout.fillWidth: true }
        NotificationProgress { of: cover.of; Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs + 2 }
        NotificationPills { of: cover.of; Layout.topMargin: Theme.spaceXs + 2 }
        NotificationReply { of: cover.of; Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
    }
}
