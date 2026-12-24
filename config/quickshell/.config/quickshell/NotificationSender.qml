import QtQuick

// "New" dot, the alert mark and the app's name.
Row {
    id: sender
    required property var of
    property bool named: true
    property bool alert: of.critical
    spacing: Theme.spaceXs + 2
    Rectangle {
        visible: sender.of.missed
        anchors.verticalCenter: parent.verticalCenter
        width: 8; height: 8; radius: 4
        color: Theme.accent
        Accessible.role: Accessible.StaticText
        Accessible.name: "New"
    }
    Text { visible: sender.alert; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0026}"; color: Theme.warning
           font { family: Theme.iconFont; pixelSize: Notifications.fontMeta } }
    NotificationLine { visible: sender.named; width: Math.min(implicitWidth, sender.width - x); text: sender.of.app; color: Theme.subtext
           font { pixelSize: Notifications.fontMeta; weight: Font.DemiBold } }
}
