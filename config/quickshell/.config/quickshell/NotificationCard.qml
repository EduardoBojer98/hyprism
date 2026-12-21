import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts

// One notification: app icon, app name and age, title, body and the app's buttons. Used for the
// banners and in the notification centre. Click to open it in the app, × to dismiss.
// Padding, icon and type sizes and how many lines of text show come from Notifications (Settings > Density, Text size).
// A soft card: the icon in a soft circle, a folded group peeks out as two card edges. How a banner arrives is Notifications.qml's.
Glass {
    id: card

    property var notification              // a live Notification, or a saved record (Notifications.qml)
    property bool banner: false
    property int stacked: 0                // more notifications folded behind this one
    readonly property bool hovered: area.containsMouse || closeArea.containsMouse || replying   // a banner waits while you type
    property bool replying: false
    // in the centre: arrived since you last looked (timed out unseen, or held by Do Not Disturb)
    readonly property bool missed: !banner && !!notification && Notifications.missed(notification)
    // the app takes a typed reply (a chat app): a field under the text, Enter sends it
    readonly property bool canReply: !!notification?.hasInlineReply && (banner || stacked === 0)
    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property var buttons: (notification?.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "")
    readonly property int pad: Notifications.pad
    readonly property bool showButtons: Config.notifications.showActions && (banner || stacked === 0)
    readonly property color ink: Theme.text
    readonly property color inkSoft: Theme.subtext
    signal expandRequested()
    Accessible.role: Accessible.Alert
    Accessible.name: [card.notification?.appName, card.notification?.summary].filter(s => s).join(": ")
    Accessible.description: card.notification?.body ?? ""
    Accessible.onPressAction: open()
    Accessible.focusable: !banner
    readonly property bool notificationCard: true   // NotificationCenter walks the cards by this

    // keyboard (in the notification centre): Tab or the arrows to a card, Enter opens it, Delete dismisses it
    activeFocusOnTab: !banner
    // in the notification centre a folded group opens; a banner opens its newest
    function open() { if (card.stacked > 0 && !card.banner) card.expandRequested(); else if (card.notification) Notifications.activate(card.notification) }
    Keys.onReturnPressed: open()
    Keys.onEnterPressed: open()
    Keys.onSpacePressed: open()
    FocusRing {}

    implicitHeight: content.implicitHeight + pad * 2
    strong: true
    radius: flat ? Theme.radius : Theme.radiusLarge
    color: flat ? Theme.fill : Theme.glassStrong
    border.color: critical ? Theme.warning : Theme.stroke
    border.width: critical || !flat ? Math.max(1, Theme.line) : 0

    // a folded group peeks out underneath as up to two card edges (not lines: they say "+n more")
    Repeater {
        model: Math.min(card.stacked, 2)
        Rectangle {
            required property int index
            z: -1 - index
            x: (index + 1) * 8; width: card.width - x * 2
            // below the card, never under it: a see-through (glass) card would show it through as grey bars
            y: card.height - 1; height: (index + 1) * 6
            radius: Math.min(card.radius, 6)
            // a solid raised tone with an edge: a faint fill or glass reads as nothing on a dark panel
            color: Theme.raised
            border { color: Theme.stroke; width: 1 }
            opacity: 1 - index * 0.3
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.open()
    }

    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: card.pad }
        spacing: Theme.spaceS

        Rectangle {   // the app icon, in a soft circle
            id: icon
            readonly property string src: card.notification ? Notifications.iconOf(card.notification) : ""
            Layout.alignment: Qt.AlignTop
            visible: src !== "" && Config.notifications.showIcons
            implicitWidth: Notifications.iconSize + Theme.spaceS
            implicitHeight: implicitWidth
            radius: width / 2
            color: Theme.accentWash
            IconImage {
                id: image
                anchors.centerIn: parent
                implicitSize: Notifications.iconSmall
                source: icon.src
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                Layout.rightMargin: closeButton.visible ? closeButton.width : 0   // the × sits over this row
                Rectangle {   // missed: an accent dot before the app's name
                    visible: card.missed
                    implicitWidth: 8; implicitHeight: 8; radius: 4
                    color: card.red ? Theme.errorText : Theme.accent
                    Accessible.role: Accessible.StaticText
                    Accessible.name: "New"
                }
                Text {
                    id: appName
                    Layout.fillWidth: true
                    text: card.notification?.appName ?? ""
                    color: card.inkSoft
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: Notifications.fontMeta; weight: Font.DemiBold }
                }
                Text {
                    visible: !card.hovered || card.stacked > 0
                    text: card.stacked > 0 ? `${card.stacked} more` : card.notification ? Notifications.ago(card.notification) : ""
                    color: card.red ? Theme.errorText : Theme.muted
                    font { family: Theme.font; pixelSize: Notifications.fontMeta }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.notification?.summary ?? ""
                color: card.ink
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Notifications.fontHead; weight: Font.DemiBold }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.notification?.body ?? ""
                color: card.inkSoft
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: Notifications.lines + (card.banner ? 0 : 1)
                elide: Text.ElideRight
                font { family: Theme.font; pixelSize: Notifications.fontBody }
            }
            RowLayout {
                visible: card.buttons.length > 0 && card.showButtons
                Layout.topMargin: Theme.spaceXs
                spacing: Theme.spaceXs
                Repeater {
                    model: card.buttons.slice(0, 3)
                    PillButton { required property var modelData; text: modelData.text; onClicked: modelData.invoke() }
                }
            }
            TextField {   // the reply
                visible: card.canReply
                Layout.topMargin: Theme.spaceXs
                placeholder: card.notification?.inlineReplyPlaceholder || "Write a reply"
                onTextChanged: card.replying = text !== ""
                onAccepted: if (text.trim() !== "") { card.notification.sendInlineReply(text); text = "" }
                Layout.fillWidth: true
            }
        }
    }

    // dismiss, shown on hover
    Rectangle {
        id: closeButton
        anchors { top: parent.top; right: parent.right; rightMargin: Theme.spaceXs + 2; topMargin: Theme.spaceXs + 2 }
        width: Theme.glyphL + 2; height: width; radius: width / 2
        visible: (card.hovered || card.activeFocus) && (card.banner || card.stacked === 0)
        color: closeArea.containsMouse ? Theme.fillActive : Theme.fillHover
        Text { anchors.centerIn: parent; text: "\u{F0156}"; color: card.ink; font { family: Theme.iconFont; pixelSize: Theme.glyphXs } }
        MouseArea {
            id: closeArea
            Accessible.role: Accessible.Button
            Accessible.name: "Dismiss"
            Accessible.onPressAction: card.notification?.dismiss()
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.notification?.dismiss()
        }
    }
}