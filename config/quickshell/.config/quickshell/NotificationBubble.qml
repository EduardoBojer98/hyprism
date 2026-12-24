import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Notification design "bubble": a chat message. The app's icon (or the sender's picture) stands on the desktop, the
// text is a bubble that points at it, and the app's buttons are answers underneath.
Item {
    id: bubble
    required property var of       // its NotificationCard
    readonly property color ground: of.flat ? Theme.fill : Theme.glassStrong
    readonly property real groundHeight: box.height   // a folded group peeks out under the bubble, not under the answers
    implicitHeight: Math.max(face.height, (answers.visible ? answers.y + answers.height : box.height))

    Rectangle {
        id: face
        visible: bubble.of.critical || bubble.of.iconSrc !== ""
        width: Notifications.iconSize + Theme.spaceM; height: width
        radius: Theme.radius === 0 ? 0 : width / 2
        color: bubble.of.critical ? Theme.warning : bubble.ground
        border { color: bubble.of.critical ? "transparent" : Theme.stroke; width: bubble.of.flat ? 0 : 1 }
        Text { visible: bubble.of.critical; anchors.centerIn: parent; text: "\u{F0026}"; color: Themes.textOn(Theme.warning, Theme.c)
               font { family: Theme.iconFont; pixelSize: Notifications.iconSmall } }
        ClippingRectangle {
            visible: !bubble.of.critical
            anchors.centerIn: parent
            width: bubble.of.picture ? parent.width : Notifications.iconSmall; height: width
            radius: bubble.of.picture ? parent.radius : 0
            color: "transparent"
            IconImage { visible: !bubble.of.picture; anchors.fill: parent; source: bubble.of.picture ? "" : bubble.of.iconSrc }
            Image { visible: bubble.of.picture; anchors.fill: parent; source: bubble.of.picture ? bubble.of.iconSrc : ""; sourceSize.width: 256; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
    }
    Rectangle {
        id: box
        anchors { left: parent.left; leftMargin: bubble.of.bubbleLeft; right: parent.right }
        height: words.implicitHeight + 2 * bubble.of.pad
        radius: Theme.radius === 0 ? 0 : Theme.radiusLarge + 4
        topLeftRadius: face.visible ? Math.min(radius, 4) : radius   // the corner that points at the face
        color: bubble.ground
        border { color: bubble.of.critical ? Theme.warning : bubble.of.flat ? "transparent" : Theme.stroke; width: Math.max(1, Theme.line) }
        ColumnLayout {
            id: words
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: bubble.of.pad; leftMargin: bubble.of.pad + Theme.spaceXs; rightMargin: bubble.of.pad + Theme.spaceXs }
            spacing: 2
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceS
                NotificationTitle { of: bubble.of; Layout.fillWidth: true }
                NotificationSender { of: bubble.of; visible: bubble.of.missed; named: false }
                NotificationAge { of: bubble.of }
            }
            NotificationBody { of: bubble.of; Layout.fillWidth: true }
            NotificationProgress { of: bubble.of; Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
        }
    }
    Column {
        id: answers
        anchors { left: box.left; right: parent.right; top: box.bottom; topMargin: Theme.spaceXs + (bubble.of.stacked > 0 ? Theme.spaceM : 0) }
        visible: bubble.of.buttons.length > 0 || bubble.of.canReply
        spacing: Theme.spaceXs
        Row {
            spacing: Theme.spaceXs
            Repeater {
                model: bubble.of.buttons
                Rectangle {   // a ground of its own: the button's see-through fill would sit on the bare wallpaper
                    id: answer
                    required property var modelData
                    width: press.width; height: press.height; radius: press.radius
                    color: bubble.of.flat ? "transparent" : Theme.glassStrong
                    PillButton { id: press; text: answer.modelData.text; onClicked: answer.modelData.invoke() }
                }
            }
        }
        Rectangle {
            visible: bubble.of.canReply
            width: parent.width; height: reply.height; radius: reply.radius
            color: bubble.of.flat ? "transparent" : Theme.glassStrong
            NotificationReply { id: reply; of: bubble.of; width: parent.width }
        }
    }
}
