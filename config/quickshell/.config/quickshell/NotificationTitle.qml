import QtQuick

// A notification's title. In every part, `of` is the NotificationCard it belongs to.
NotificationLine {
    required property var of
    visible: text !== ""
    text: of.title
    font { pixelSize: Notifications.fontHead; weight: Font.DemiBold }
}
