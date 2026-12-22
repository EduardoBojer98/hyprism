import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// The dock in one of its looks at the foot of a small screen, with your first pinned apps (Settings > Dock > Look).
// The same shapes as Dock.qml, at `k` of their size.
DeskPicture {
    id: pic
    property string look: "theme"
    readonly property real k: 0.5
    readonly property real tint: Config.dock.tint / 100
    readonly property color base: Theme.dockStyle.fill === "ink" ? Theme.text : Theme.surfaceColor
    shade: 0.1
    Item {
        id: box
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: pic.look === "theme" ? 0 : 8 }
        width: icons.width + 12; height: 30
        readonly property real corner: Theme.dockStyle.shape === "pill" ? height / 2 : Theme.radiusPanel * pic.k
        Item {   // attached: the notch, turned over
            visible: pic.look === "theme"
            anchors.centerIn: parent
            width: box.width / pic.k; height: box.height / pic.k
            scale: pic.k
            rotation: 180
            Notch {}
        }
        RectangularShadow {
            visible: pic.look === "solid" || pic.look === "frosted"
            anchors.fill: parent
            offset.y: 3; blur: 10
            radius: box.corner
            color: Theme.shadow
        }
        ClippingRectangle {   // frosted: the wallpaper behind it, blurred
            visible: pic.look === "frosted"
            anchors.fill: parent
            radius: box.corner
            color: "transparent"
            Image {
                x: -box.x; y: -box.y
                width: pic.width; height: pic.height
                source: Wallpapers.current ? "file://" + Wallpapers.current : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 320
                layer.enabled: pic.look === "frosted"
                layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 24 }
            }
        }
        Rectangle {
            visible: pic.look !== "theme" && pic.look !== "none"
            anchors.fill: parent
            radius: box.corner
            color: pic.look === "solid" ? (Theme.dockStyle.fill === "glass" ? Theme.glass : pic.base) : Qt.alpha(pic.base, pic.tint)
            border { width: pic.look === "clear" && pic.tint === 0 ? 0 : 1; color: pic.look === "frosted" ? Qt.alpha(Theme.text, 0.25) : Theme.stroke }
        }
        Row {
            id: icons
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: Config.dock.pinned.slice(0, 4)
                IconImage { required property string modelData; implicitSize: 20; source: Quickshell.iconPath(DesktopEntries.byId(modelData)?.icon ?? "", "application-x-executable") }
            }
        }
    }
}
