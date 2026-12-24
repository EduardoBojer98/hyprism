import QtQuick

// A notification's text, cut off after as many lines as the density allows (one more in the notification centre).
NotificationLine {
    required property var of
    visible: text !== ""
    text: of.bodyText
    color: Theme.subtext
    textFormat: Text.StyledText
    wrapMode: Text.Wrap
    maximumLineCount: Notifications.lines + (of.banner ? 0 : 1)
}
