import QtQuick

// A line of text in a notification, at the size Settings > Notifications picks. The other parts build on it.
Text {
    elide: Text.ElideRight
    color: Theme.text
    font { family: Theme.font; pixelSize: Notifications.fontBody }
}
