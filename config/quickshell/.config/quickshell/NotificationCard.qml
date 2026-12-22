import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts

// One notification, for the banners and in the notification centre, in one of three designs (Config.notifications.style):
//   tile     a picture block down the side, the text beside it, the app's buttons as a footer across the card
//   capsule  one line in a pill; under the pointer it opens to the whole text and the buttons (the centre: always open)
//   feed     the time in a column, no icon block; banners join into one list
// Click to open it in the app, × to dismiss. Padding, icon and type sizes and how many lines of text show come from
// Notifications (Settings > Density, Text size). How a banner arrives is Notifications.qml's.
Glass {
    id: card

    property var notification              // a live Notification, or a saved record (Notifications.qml)
    property string look: Config.notifications.style
    property bool banner: false
    property int stacked: 0                // more notifications folded behind this one
    property bool first: true              // its place among joined banners (feed)
    property bool last: true
    property bool open: !banner || hovered || forceOpen   // capsule: opened to the whole text
    property bool forceOpen: false         // the pictures in Settings
    readonly property bool hovered: hover.hovered || replying   // a banner waits while you type
    property bool replying: false
    // in the centre: arrived since you last looked (timed out unseen, or held by Do Not Disturb)
    readonly property bool missed: !banner && !!notification && Notifications.missed(notification)
    // the app takes a typed reply (a chat app): a field under the text, Enter sends it
    readonly property bool canReply: !!notification?.hasInlineReply && (banner || stacked === 0)
    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property var buttons: Config.notifications.showActions && (banner || stacked === 0)
        ? (notification?.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "").slice(0, 3) : []
    // how far along (0..1, -1: not said): the "value" hint downloads and copies send, 0 to 100
    readonly property real progress: isFinite(parseFloat(notification?.hints?.value)) ? Math.max(0, Math.min(1, Number(notification.hints.value) / 100)) : -1
    readonly property string title: notification?.summary ?? ""
    readonly property string bodyText: notification?.body ?? ""
    readonly property string app: notification?.appName ?? ""
    readonly property string age: notification ? Notifications.ago(notification) : ""
    // a picture given as a file comes as image://icon/<its path>: read the file itself, whole
    readonly property string iconSrc: notification && Config.notifications.showIcons ? Notifications.iconOf(notification).replace(/^image:\/\/icon\/(?=\/)/, "file://") : ""
    readonly property bool picture: !!notification?.image && iconSrc !== "" && !iconSrc.startsWith("image://icon")   // a photo or cover, not an app icon
    readonly property int pad: Notifications.pad
    signal expandRequested()
    Accessible.role: Accessible.Alert
    Accessible.name: [app, critical ? "critical" : "", title].filter(s => s).join(": ")
    Accessible.description: bodyText
    Accessible.onPressAction: activate()
    Accessible.focusable: !banner
    readonly property bool notificationCard: true   // NotificationCenter walks the cards by this

    // keyboard (in the notification centre): Tab or the arrows to a card, Enter opens it, Delete dismisses it
    activeFocusOnTab: !banner
    // in the notification centre a folded group opens; a banner opens its newest
    function activate() { if (stacked > 0 && !banner) expandRequested(); else if (notification) Notifications.activate(notification) }
    Keys.onReturnPressed: activate()
    Keys.onEnterPressed: activate()
    Keys.onSpacePressed: activate()
    FocusRing {}

    readonly property bool joined: look === "feed" && banner
    readonly property bool pill: look === "capsule" && !open
    implicitHeight: body.item ? body.item.implicitHeight : 0
    strong: true
    hung: joined   // the joined list draws its own ground below
    radius: Theme.radius === 0 ? 0 : pill ? height / 2 : flat ? Theme.radius : Theme.radiusLarge
    color: joined ? "transparent" : flat ? Theme.fill : Theme.glassStrong
    border.color: joined ? "transparent" : critical ? Theme.warning : Theme.stroke
    border.width: joined ? 0 : critical || !flat ? Math.max(1, Theme.line) : 0

    Rectangle {   // feed: one ground for the whole list, round only at its ends
        visible: card.joined
        anchors.fill: parent
        z: -1
        color: Theme.glassStrong
        border { color: Theme.stroke; width: Math.max(1, Theme.line) }
        topLeftRadius: card.first ? Theme.radiusLarge : 0
        topRightRadius: topLeftRadius
        bottomLeftRadius: card.last ? Theme.radiusLarge : 0
        bottomRightRadius: bottomLeftRadius
    }

    // a folded group peeks out underneath as up to two card edges (the feed only says "+2")
    Repeater {
        model: card.look === "feed" ? 0 : Math.min(card.stacked, 2)
        Rectangle {
            required property int index
            readonly property int inset: card.pill ? card.radius : 0   // under a pill's straight part
            z: -1 - index
            x: inset + (index + 1) * 8; width: card.width - x * 2
            // below the card, never under it: a see-through (glass) card would show it through as grey bars
            y: card.height - 1; height: (index + 1) * 6
            radius: Math.min(card.radius, 6)
            // a solid raised tone with an edge: a faint fill or glass reads as nothing on a dark panel
            color: Theme.raised
            border { color: Theme.stroke; width: 1 }
            opacity: 1 - index * 0.3
        }
    }

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: card.activate()
    }

    // ---- the parts every design is made of --------------------------------------------------------
    component Line: Text {
        elide: Text.ElideRight
        color: Theme.text
        font { family: Theme.font; pixelSize: Notifications.fontBody }
    }
    component Title: Line {
        visible: text !== ""
        text: card.title
        font { pixelSize: Notifications.fontHead; weight: Font.DemiBold }
    }
    component BodyText: Line {
        visible: text !== ""
        text: card.bodyText
        color: Theme.subtext
        textFormat: Text.StyledText
        wrapMode: Text.Wrap
        maximumLineCount: Notifications.lines + (card.banner ? 0 : 1)
    }
    // "New" dot, the alert mark and the app's name
    component Sender: Row {
        id: sender
        property bool named: true
        property bool alert: card.critical
        spacing: Theme.spaceXs + 2
        Rectangle {
            visible: card.missed
            anchors.verticalCenter: parent.verticalCenter
            width: 8; height: 8; radius: 4
            color: Theme.accent
            Accessible.role: Accessible.StaticText
            Accessible.name: "New"
        }
        Text { visible: sender.alert; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0026}"; color: Theme.warning
               font { family: Theme.iconFont; pixelSize: Notifications.fontMeta } }
        Line { visible: sender.named; width: Math.min(implicitWidth, sender.width - x); text: card.app; color: Theme.subtext
               font { pixelSize: Notifications.fontMeta; weight: Font.DemiBold } }
    }
    // its age, or how many more are folded behind it; the × takes its place under the pointer
    component Age: Line {
        opacity: closeButton.visible ? 0 : 1
        text: card.stacked > 0 ? "+" + card.stacked : card.age
        color: card.stacked > 0 ? Theme.text : Theme.muted
        font { pixelSize: Notifications.fontMeta; weight: card.stacked > 0 ? Font.DemiBold : Font.Normal }
    }
    component Progress: Rectangle {
        visible: card.progress >= 0
        implicitHeight: 4
        radius: Theme.radius === 0 ? 0 : 2
        color: Theme.fillActive
        Accessible.role: Accessible.ProgressBar
        Accessible.name: Math.round(card.progress * 100) + "%"
        Rectangle {
            width: parent.width * Math.max(0, card.progress); height: parent.height; radius: parent.radius
            color: Theme.accent
            Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
        }
    }
    component Pills: Row {
        visible: card.buttons.length > 0
        spacing: Theme.spaceXs
        Repeater {
            model: card.buttons
            PillButton { required property var modelData; text: modelData.text; onClicked: modelData.invoke() }
        }
    }
    component Reply: TextField {
        visible: card.canReply
        placeholder: card.notification?.inlineReplyPlaceholder || "Write a reply"
        onTextChanged: card.replying = text !== ""
        onAccepted: if (text.trim() !== "") { card.notification.sendInlineReply(text); text = "" }
    }

    Loader {
        id: body
        width: parent.width
        sourceComponent: card.look === "capsule" ? capsule : card.look === "feed" ? feed : tile
    }

    // ---- tile ----------------------------------------------------------------------------------------
    Component {
        id: tile
        Column {
            RowLayout {
                width: parent.width
                spacing: 0
                ClippingRectangle {   // the picture, the app's icon on a tint, or the alert mark
                    id: block
                    visible: card.critical || card.iconSrc !== ""
                    Layout.fillHeight: true
                    Layout.margins: Theme.spaceXs + 2
                    Layout.rightMargin: 0
                    Layout.minimumHeight: Notifications.iconSize * 2.3
                    implicitWidth: Notifications.iconSize * 2.3
                    radius: Theme.radius === 0 ? 0 : Math.max(Theme.radiusSmall, card.radius - Theme.spaceXs - 2)
                    color: card.critical ? Theme.warning : Theme.accentWash
                    Image {
                        visible: card.picture && !card.critical
                        anchors.fill: parent
                        source: card.picture ? card.iconSrc : ""
                        sourceSize.width: 256
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    IconImage { visible: !card.picture && !card.critical; anchors.centerIn: parent; implicitSize: Notifications.iconSize * 1.2; source: card.iconSrc }
                    Text { visible: card.critical; anchors.centerIn: parent; text: "\u{F0026}"; color: Themes.textOn(Theme.warning, Theme.c)
                           font { family: Theme.iconFont; pixelSize: Notifications.iconSize } }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.margins: card.pad
                    Layout.leftMargin: block.visible ? Theme.spaceM : card.pad + Theme.spaceXs
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        Sender { Layout.fillWidth: true; alert: card.critical && !block.visible }
                        Age {}
                    }
                    Title { Layout.fillWidth: true }
                    BodyText { Layout.fillWidth: true }
                    Progress { Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs + 2 }
                    Reply { Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
                }
            }
            Rectangle { visible: card.buttons.length > 0; width: parent.width; height: 1; color: Theme.stroke }
            Row {   // the buttons, side by side across the whole foot
                visible: card.buttons.length > 0
                width: parent.width
                Repeater {
                    model: card.buttons
                    Item {
                        id: cell
                        required property var modelData
                        required property int index
                        width: parent.width / card.buttons.length
                        height: Math.max(36, Theme.hit)
                        Rectangle { visible: cell.index > 0; width: 1; height: parent.height; color: Theme.stroke }
                        Rectangle { anchors { fill: parent; margins: 4 }
                                    radius: Math.max(0, card.radius - 4); color: cellArea.containsMouse ? Theme.fillHover : "transparent" }
                        Line { anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 2 * Theme.spaceS); text: cell.modelData.text
                               font { pixelSize: Notifications.fontMeta; weight: Font.DemiBold } }
                        activeFocusOnTab: !card.banner
                        Keys.onReturnPressed: modelData.invoke()
                        Keys.onSpacePressed: modelData.invoke()
                        FocusRing {}
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.text
                        Accessible.onPressAction: modelData.invoke()
                        MouseArea { id: cellArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cell.modelData.invoke() }
                    }
                }
            }
        }
    }

    // ---- capsule -------------------------------------------------------------------------------------
    Component {
        id: capsule
        Item {
            readonly property int inset: Theme.spaceXs + 2
            implicitHeight: Math.max(disc.height, card.open ? words.implicitHeight : 0) + 2 * inset
            Rectangle {
                id: disc
                x: parent.inset; y: parent.inset
                width: Notifications.iconSize + Theme.spaceS; height: width
                radius: Theme.radius === 0 ? 0 : width / 2
                color: card.critical ? Theme.warning : Theme.accentWash
                visible: card.critical || card.iconSrc !== ""
                Text { visible: card.critical; anchors.centerIn: parent; text: "\u{F0026}"; color: Themes.textOn(Theme.warning, Theme.c)
                       font { family: Theme.iconFont; pixelSize: Notifications.iconSmall } }
                ClippingRectangle {
                    visible: !card.critical
                    anchors.centerIn: parent
                    width: card.picture ? parent.width : Notifications.iconSmall; height: width
                    radius: card.picture ? parent.radius : 0
                    color: "transparent"
                    IconImage { visible: !card.picture; anchors.fill: parent; source: card.picture ? "" : card.iconSrc }
                    Image { visible: card.picture; anchors.fill: parent; source: card.picture ? card.iconSrc : ""; sourceSize.width: 256; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
            }
            RowLayout {   // closed: the title and as much of the text as fits
                visible: !card.open
                anchors { left: disc.visible ? disc.right : parent.left; leftMargin: disc.visible ? Theme.spaceS + 2 : Theme.spaceL
                          right: parent.right; rightMargin: Theme.spaceL; verticalCenter: disc.verticalCenter }
                spacing: Theme.spaceS
                Title { Layout.maximumWidth: parent.width * 0.6; Layout.fillWidth: card.bodyText === ""; font.pixelSize: Notifications.fontBody }
                BodyText { Layout.fillWidth: true; wrapMode: Text.NoWrap; maximumLineCount: 1; text: card.bodyText.replace(/\n|<br ?\/?>/g, " ") }
                Progress { Layout.preferredWidth: 56 }
                Age {}
            }
            ColumnLayout {   // open
                id: words
                visible: card.open
                anchors { left: disc.visible ? disc.right : parent.left; leftMargin: disc.visible ? Theme.spaceS + 2 : Theme.spaceL
                          right: parent.right; rightMargin: Theme.spaceL; top: parent.top; topMargin: parent.inset }
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Layout.minimumHeight: disc.height
                    Title { Layout.fillWidth: true; font.pixelSize: Notifications.fontBody }
                    Sender { visible: card.missed; named: false }
                    Age {}
                }
                BodyText { Layout.fillWidth: true }
                Progress { Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
                Pills { Layout.topMargin: Theme.spaceXs }
                Reply { Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
                Item { implicitHeight: Theme.spaceXs }
            }
        }
    }

    // ---- feed ----------------------------------------------------------------------------------------
    Component {
        id: feed
        Item {
            implicitHeight: entry.implicitHeight + 2 * (card.pad + 2)
            Line {   // when it came
                id: clock
                x: card.pad + Theme.spaceXs; y: entry.y + heading.y + (heading.height - height) / 2
                width: Math.round(Notifications.fontMeta * 3.2)
                text: card.notification ? Qt.formatTime(new Date(Notifications.timeOf(card.notification)), Config.bar.clock24 ? "HH:mm" : "h:mm") : ""
                color: card.critical ? Theme.warning : Theme.muted
                font { pixelSize: Notifications.fontMeta; features: { "tnum": 1 } }
            }
            ColumnLayout {
                id: entry
                anchors { left: clock.right; leftMargin: Theme.spaceS; right: parent.right; rightMargin: card.pad + Theme.spaceXs; top: parent.top; topMargin: card.pad + 2 }
                spacing: 2
                RowLayout {
                    id: heading
                    Layout.fillWidth: true
                    spacing: Theme.spaceS
                    Sender { visible: card.missed || card.critical; named: false }
                    Title { Layout.fillWidth: true; font.pixelSize: Notifications.fontBody }
                    IconImage { visible: card.iconSrc !== ""; implicitSize: Notifications.fontMeta + 4; source: card.iconSrc; opacity: closeButton.visible ? 0 : 1 }
                    Line { Layout.maximumWidth: card.width * 0.3; text: card.app + (card.stacked > 0 ? " +" + card.stacked : ""); color: Theme.muted
                           opacity: closeButton.visible ? 0 : 1; font.pixelSize: Notifications.fontMeta }
                }
                BodyText { Layout.fillWidth: true }
                Progress { Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
                Row {   // the buttons as words
                    visible: card.buttons.length > 0
                    Layout.topMargin: Theme.spaceXs
                    spacing: Theme.spaceL
                    Repeater {
                        model: card.buttons
                        Line {
                            id: link
                            required property var modelData
                            text: modelData.text
                            color: Theme.accent
                            font { pixelSize: Notifications.fontMeta; weight: Font.DemiBold; underline: linkArea.containsMouse }
                            activeFocusOnTab: !card.banner
                            Keys.onReturnPressed: modelData.invoke()
                            Keys.onSpacePressed: modelData.invoke()
                            FocusRing {}
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData.text
                            Accessible.onPressAction: modelData.invoke()
                            MouseArea { id: linkArea; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: link.modelData.invoke() }
                        }
                    }
                }
                Reply { Layout.fillWidth: true; Layout.topMargin: Theme.spaceXs }
            }
        }
    }

    // dismiss, shown under the pointer or with the keyboard on the card
    Rectangle {
        id: closeButton
        anchors { top: parent.top; right: parent.right; margins: Theme.spaceS }
        width: Theme.glyphL + 4; height: width; radius: Theme.radius === 0 ? 0 : width / 2
        visible: (hover.hovered || card.activeFocus) && (card.banner || card.stacked === 0)
        color: closeArea.containsMouse ? Theme.fillActive : Theme.fillHover
        Text { anchors.centerIn: parent; text: "\u{F0156}"; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyphXs } }
        MouseArea {
            id: closeArea
            Accessible.role: Accessible.Button
            Accessible.name: "Dismiss"
            Accessible.onPressAction: card.notification?.dismiss()
            anchors { fill: parent; margins: -4 }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.notification?.dismiss()
        }
    }
}
