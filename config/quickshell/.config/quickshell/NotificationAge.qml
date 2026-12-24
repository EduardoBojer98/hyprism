import QtQuick

// A notification's age, or how many more are folded behind it; the × takes its place under the pointer.
NotificationLine {
    required property var of
    opacity: of.closeShown ? 0 : 1
    text: of.stacked > 0 ? "+" + of.stacked : of.age
    color: of.stacked > 0 ? Theme.text : Theme.muted
    font { pixelSize: Notifications.fontMeta; weight: of.stacked > 0 ? Font.DemiBold : Font.Normal }
}
