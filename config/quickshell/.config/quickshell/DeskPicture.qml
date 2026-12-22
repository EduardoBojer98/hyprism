import Quickshell.Widgets
import QtQuick

// Your wallpaper as a small screen for Settings to draw on: DeskPicture { WindowPicture { … } }
ClippingRectangle {
    id: desk
    property real shade: 0.25            // darkens the wallpaper, so what is drawn on it leads
    default property alias content: room.data
    radius: Theme.radiusSmall
    color: Theme.base
    Image {
        anchors.fill: parent
        source: Wallpapers.current ? "file://" + Wallpapers.current : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 640
        opacity: 1 - desk.shade
    }
    Item { id: room; anchors.fill: parent }
}
