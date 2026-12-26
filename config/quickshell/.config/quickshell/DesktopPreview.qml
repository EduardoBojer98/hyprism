import Quickshell
import QtQuick

// A small drawing of your screen for Settings: the wallpaper, the menu bar and dock where they are now (place,
// size, shape, gap), a window, and on request the on-screen display or the hot corners. `show` picks the part
// the page is about; the rest fades back. Everything follows the live values, so a pick moves it at once.
Item {
    id: pv

    property string show: "bar"          // theme (everything) | bar | dock | widgets | osd | corners
    property var corners: ({})          // show: "corners": { topLeft: "Mission Control", ... } ("" = nothing)

    readonly property real sw: Math.min(width, 400)
    readonly property real sh: sw * 0.5625
    readonly property real s: sw / 1920 * 1.6     // screen scale, a little exaggerated so a 30 px bar still reads
    function dim(part) { return pv.show === part || pv.show === "theme" ? 1 : 0.45 }

    implicitHeight: sh + Theme.spaceM * 2
    Accessible.role: Accessible.Graphic
    Accessible.name: "Preview of the " + ({ theme: "desktop", bar: "menu bar", dock: "dock", widgets: "widget panel", osd: "on-screen display", corners: "hot corners" })[show]

    component Glide: Behavior { enabled: Theme.moves; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }

    Rectangle {
        id: screen
        anchors.centerIn: parent
        width: pv.sw; height: pv.sh
        radius: Theme.radiusSmall
        color: Theme.base
        border { color: Theme.stroke; width: 1 }
        clip: true
        Image { anchors { fill: parent; margins: 1 } source: Wallpapers.current ? "file://" + Wallpapers.current : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 800; opacity: 0.85 }

        // the room the bar and a reserving dock leave, for the window
        readonly property real bt: island.h
        readonly property real dt: dock.visible ? dock.t + dock.lift : 0
        function room(side) { return (Theme.barEdge === side ? bt : 0) + (Theme.dockEdge === side ? dt : 0) + 8 * pv.s }

        Rectangle {   // a window, in the middle of the room left over
            readonly property real l: screen.room("left")
            readonly property real r: screen.room("right")
            readonly property real t: screen.room("top")
            readonly property real b: screen.room("bottom")
            width: (screen.width - l - r) * 0.62
            height: (screen.height - t - b) * 0.66
            x: l + (screen.width - l - r - width) / 2
            y: t + (screen.height - t - b - height) / 2
            radius: Math.min(Theme.radius, 18) * pv.s
            color: Qt.alpha(Theme.surfaceColor, 0.9)
            border { color: Theme.strokeStrong; width: 1 }
            opacity: pv.show === "theme" ? 1 : 0.5
            Glide on x {}
            Glide on y {}
            Glide on width {}
            Glide on height {}
            Column {   // show: "theme": what the look changes inside a window: type, a button, a switch, a chosen row
                visible: pv.show === "theme"
                anchors { fill: parent; margins: 14 }
                spacing: 9
                Text { text: "Aa  Your look"; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold } }
                Rectangle {
                    width: parent.width; height: 20; radius: Theme.radiusSmall
                    color: Theme.fillActive
                    Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.4; height: 4; radius: 2; color: Theme.text }
                }
                Row {
                    spacing: 8
                    Rectangle {
                        width: 58; height: 20; radius: Math.min(10, Theme.radius)
                        color: Theme.accent
                        Text { anchors.centerIn: parent; text: "Done"; color: Theme.accentText; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold } }
                    }
                    Rectangle {
                        width: 34; height: 20; radius: Theme.radius === 0 ? 0 : 10; color: Theme.accent
                        Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter; margins: 3 } width: 14; height: 14; radius: Theme.radius === 0 ? 0 : 7; color: Theme.thumb }
                    }
                    Rectangle { width: 20; height: 20; radius: Theme.radius === 0 ? 0 : 10; color: Theme.accent2 }
                }
            }
            Column {
                visible: pv.show !== "theme"
                x: 10 * pv.s + 4; y: 10 * pv.s + 4
                spacing: 4
                Repeater { model: [0.5, 0.35, 0.42]; Rectangle { required property real modelData; width: screen.width * modelData * 0.6; height: 3; radius: 1.5; color: Theme.muted; opacity: 0.6 } }
            }
        }

        Item {   // the island: a notch at the top centre and a small pill at each top corner, as Island.qml draws them
            id: island
            readonly property real h: Theme.islandNotch * pv.s
            readonly property real r: Math.min(Theme.islandNotchRadius * pv.s, h / 2)
            opacity: pv.dim("bar")
            Glide on opacity {}
            // what each pill holds, as the bar shows it: workspaces (the busy one an accent disc), the clock, the status icons and the battery
            component Content: Row {
                required property string kind
                anchors.centerIn: parent
                spacing: island.h * 0.2
                Repeater {
                    model: kind === "left" ? 4 : kind === "right" ? 4 : 0
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: island.h * (kind === "left" && index === 2 ? 0.5 : 0.28); height: width; radius: kind === "left" && index !== 1 ? width / 2 : width * 0.25
                        color: kind === "left" && index === 2 ? Theme.accent : Theme.islandDim
                    }
                }
                Text { visible: kind !== "left"; anchors.verticalCenter: parent.verticalCenter; text: kind === "right" ? "59%" : "00:59"; color: Theme.text
                       font { family: Theme.font; pixelSize: Math.max(5, island.h * 0.4); weight: Font.Medium } }
            }
            Repeater {   // [x, width, kind]: the left pill, the clock notch (flush with the top) and the status pill
                model: [[Theme.barMargin * pv.s, 0.075, "left"], [(screen.width - screen.width * 0.062) / 2, 0.062, "mid"],
                        [screen.width - Theme.barMargin * pv.s - screen.width * 0.115, 0.115, "right"]]
                Rectangle {
                    required property var modelData
                    x: modelData[0]; y: -island.r
                    width: screen.width * modelData[1]; height: island.h + island.r; radius: island.r
                    color: Theme.islandGround
                    border { color: pv.show === "bar" ? Theme.accent : "transparent"; width: 1 }
                    Item { y: island.r; width: parent.width; height: island.h; Content { kind: modelData[2] } }
                }
            }
        }

        Rectangle {   // the floating dock
            id: dock
            readonly property bool vertical: Theme.dockVertical
            readonly property real icon: Config.dock.iconSize * pv.s
            readonly property real pad: Theme.dockPad * pv.s
            readonly property real t: icon + pad * 2
            readonly property real len: icon * 6 + pad * 7
            readonly property real lift: Theme.dockLift * pv.s
            visible: Config.dock.enabled
            x: Theme.dockEdge === "left" ? lift + (Theme.barEdge === "left" ? screen.bt : 0)
                : Theme.dockEdge === "right" ? screen.width - t - lift - (Theme.barEdge === "right" ? screen.bt : 0)
                : (screen.width - width) / 2
            y: Theme.dockEdge === "top" ? lift + (Theme.barEdge === "top" ? screen.bt : 0)
                : Theme.dockEdge === "bottom" ? screen.height - t - lift - (Theme.barEdge === "bottom" ? screen.bt : 0)
                : (screen.height - height) / 2
            width: vertical ? t : len
            height: vertical ? len : t
            radius: Theme.dockStyle.shape === "pill" ? Math.min(width, height) / 2 : Theme.dockStyle.shape === "tile" ? Math.min(Theme.radius, 14) * pv.s : 0
            // attached: square where it meets the edge
            readonly property bool attached: Config.dock.look === "theme"
            topLeftRadius: attached && Theme.dockEdge === "left" ? 0 : radius
            topRightRadius: attached && Theme.dockEdge === "right" ? 0 : radius
            bottomLeftRadius: attached && Theme.dockEdge !== "right" ? 0 : radius
            bottomRightRadius: attached && Theme.dockEdge !== "left" ? 0 : radius
            color: Qt.alpha(pv.show === "dock" ? Qt.tint(Theme.base, Qt.alpha(Theme.accent, 0.12)) : Theme.base, ({ none: 0, clear: Config.dock.tint / 100, frosted: 0.3 + Config.dock.tint / 150 })[Config.dock.look] ?? 1)
            border { color: pv.show === "dock" ? Theme.accent : Theme.strokeStrong; width: Config.dock.look === "none" ? 0 : 1 }
            opacity: pv.dim("dock")
            Glide on x {}
            Glide on y {}
            Glide on width {}
            Glide on height {}
            Glide on opacity {}
            Grid {
                anchors.centerIn: parent
                columns: dock.vertical ? 1 : 6
                spacing: dock.pad
                Repeater { model: 6; Rectangle { width: dock.icon; height: width; radius: width * 0.28; color: Theme.text; opacity: index === 1 ? 0.95 : 0.55
                                                 required property int index } }
            }
        }

        Repeater {   // the widget panel: its tiles where they are, each with its sign
            model: pv.show === "widgets" ? Widgets.saved.map(k => Widgets.idOf(k)) : []
            Rectangle {
                required property string modelData
                readonly property var cell: Widgets.grid.cells[modelData] ?? { x: 0, y: 0, w: 1, h: 1 }
                readonly property real gap: 12 * pv.s * 0.75
                readonly property real u: Config.widgets.cell * pv.s * 0.62
                readonly property real start: Config.widgets.side === "left" ? screen.room("left") : screen.width - screen.room("right") - u * 2 - gap
                x: start + cell.x * (u + gap); y: screen.room("top") + cell.y * (u + gap)
                width: cell.w * (u + gap) - gap; height: cell.h * (u + gap) - gap
                radius: Math.min(Theme.radiusPanel * pv.s, height / 2)
                color: Theme.glassStrong
                border { color: Theme.accent; width: 1 }
                Glide on x {}
                Glide on y {}
                Glide on width {}
                Glide on height {}
                Text { anchors.centerIn: parent; text: Widgets.all[parent.modelData].glyph; color: Theme.text; font { family: Theme.iconFont; pixelSize: Math.round(parent.u * 0.5) } }
            }
        }

        Rectangle {   // the on-screen display: volume
            visible: pv.show === "osd"
            readonly property string at: Config.osd.position
            width: 150 * pv.s * 2.2; height: 26 * pv.s * 2.2
            x: (screen.width - width) / 2
            y: at === "top" ? screen.room("top") + 6 : at === "center" ? (screen.height - height) / 2 : screen.height - height - screen.room("bottom") - 6
            radius: Math.min(height / 2, Theme.radius)
            color: Theme.base
            border { color: Theme.accent; width: 1 }
            Glide on y {}
            Text { id: osdIcon; anchors { left: parent.left; leftMargin: parent.height * 0.35; verticalCenter: parent.verticalCenter } text: "\u{F057E}"; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
            Rectangle {
                anchors { left: osdIcon.right; leftMargin: 6; right: parent.right; rightMargin: parent.height * 0.4; verticalCenter: parent.verticalCenter }
                height: 4; radius: 2; color: Theme.fill
                Rectangle { width: parent.width * 0.6; height: parent.height; radius: 2; color: Theme.accent }
            }
        }

        Repeater {   // the hot corners: a quarter circle in each, lit when it does something, and what
            model: pv.show === "corners" ? [["topLeft", 0, 0], ["topRight", 1, 0], ["bottomLeft", 0, 1], ["bottomRight", 1, 1]] : []
            Item {
                id: corner
                required property var modelData
                readonly property string action: pv.corners[modelData[0]] ?? ""
                anchors.fill: parent
                Rectangle {
                    readonly property real r: 20
                    width: r * 2; height: r * 2; radius: r
                    x: corner.modelData[1] ? screen.width - r : -r
                    y: corner.modelData[2] ? screen.height - r : -r
                    color: corner.action ? Qt.alpha(Theme.accent, 0.35) : Qt.alpha(Theme.text, 0.08)
                    border { color: corner.action ? Theme.accent : Theme.stroke; width: 1 }
                }
                Rectangle {
                    visible: corner.action !== ""
                    readonly property real m: 24
                    x: corner.modelData[1] ? screen.width - width - m : m
                    y: corner.modelData[2] ? screen.height - height - m : m
                    width: Math.min(label.implicitWidth + 12, screen.width / 2 - m - 4); height: label.implicitHeight + 6
                    radius: Theme.radiusSmall
                    color: Theme.base
                    border { color: Theme.accent; width: 1 }
                    Text { id: label; anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                           text: corner.action; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                }
            }
        }
    }
}
