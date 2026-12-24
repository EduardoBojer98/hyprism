import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

// One workspace in Mission Control's strip: the wallpaper with its windows where they sit, its number and apps under it.
// Click goes there (or shows its windows: Settings > Mission Control), a window dropped on it moves there.
// `fresh`: the "New workspace" tile at the end.
Column {
    id: tile
    required property var space            // { id, x, y, w, h }
    property real tall: 112
    property bool fresh: false
    readonly property var mc: MissionControl
    readonly property real s: tall / space.h
    readonly property bool shown: !fresh && space.id === mc.viewing
    readonly property bool hot: area.containsMouse || drop.containsDrag
    readonly property var mine: fresh ? [] : mc.clients.filter(c => c.workspace.id === space.id)
    function go() { if (fresh) mc.goTo(space.id); else mc.pick(space.id) }
    spacing: Theme.spaceS

    Item {
        width: tile.space.w * tile.s
        height: tile.tall
        scale: area.pressed ? Theme.pressScale : drop.containsDrag ? 1.06 : 1
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

        ClippingRectangle {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: Theme.surfaceColor
            Image {
                anchors.fill: parent
                source: tile.mc.wallpaper
                sourceSize.width: 480   // as the backdrop's, so they share one decoded picture
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: !tile.fresh || tile.hot ? 1 : 0.4
                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
            }
            Repeater {
                model: ScriptModel { values: tile.mine.map(c => c.address) }
                // each window where it sits: a frame with its app's icon, and its picture once the big ones have
                // landed (Hyprland only pictures windows on a shown workspace)
                Item {
                    id: pane
                    required property string modelData
                    readonly property var c: tile.mine.find(x => x.address === modelData) ?? { at: [0, 0], size: [0, 0], class: "" }
                    property bool ready: false
                    readonly property string shape: c.size.join("x")
                    onShapeChanged: if (ready) again.count()
                    x: (c.at[0] - tile.space.x) * tile.s
                    y: (c.at[1] - tile.space.y) * tile.s
                    width: c.size[0] * tile.s
                    height: c.size[1] * tile.s
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusSmall / 2
                        color: Theme.surfaceColor
                        border { width: 1; color: Theme.stroke }
                    }
                    Connections { target: tile.mc; function onLandedChanged() { if (tile.mc.landed) pane.ready = true } }
                    Component.onCompleted: { ready = tile.mc.landed; if (ready) again.count() }   // just moved here
                    Timer { id: again; property int left; interval: 400   // it can take a moment to draw itself in its new shape
                        function count() { left = 3; restart() }
                        onTriggered: { mini.captureFrame(); if (--left > 0) restart() } }
                    ScreencopyView {
                        id: mini
                        anchors { fill: parent; margins: 1 }
                        readonly property QtObject target: pane.ready ? tile.mc.toplevel(pane.modelData) : null   // typed: only a real change restarts the picture (see DockWindow)
                        captureSource: target
                        live: false
                        opacity: hasContent ? 0.75 : 0   // held back a little, so the icon leads
                        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                    }
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: Math.max(Theme.glyph, Math.min(Theme.iconLarge, Math.min(parent.width, parent.height) * 0.45))
                        source: Quickshell.iconPath(DesktopEntries.heuristicLookup(pane.c.class)?.icon ?? "", "application-x-executable")
                    }
                }
            }
        }
        Text {
            visible: tile.fresh
            anchors.centerIn: parent
            text: "\u{F0415}"
            color: Theme.text
            font { family: Theme.iconFont; pixelSize: Theme.iconLarge }
        }
        Rectangle {   // the edge: accent on the workspace shown below and under a dragged window
            readonly property bool ring: tile.shown || drop.containsDrag
            anchors { fill: parent; margins: ring ? -4 : 0 }
            radius: Theme.radiusSmall + (ring && Theme.radiusSmall > 0 ? 4 : 0)
            color: "transparent"
            border { width: ring ? 2 : 1; color: ring ? Theme.accent : tile.hot ? Theme.text : Theme.strokeStrong }
        }
        MouseArea {
            id: area
            Accessible.role: Accessible.Button
            Accessible.name: tile.fresh ? "New workspace" : "Workspace " + tile.space.id
            Accessible.onPressAction: tile.go()
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.go()
        }
        DropArea { id: drop; anchors.fill: parent; onDropped: if (tile.mc.dragging) tile.mc.moveTo(tile.mc.dragging, tile.space.id) }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        // the apps on it by name, so a full row of workspaces says what is where
        readonly property var apps: Array.from(new Set(tile.mine.map(c => tile.mc.appName(c))))
        text: tile.fresh ? "New workspace" : tile.space.id + "  " + (Sys.workspaceName(tile.space.id) ? Sys.workspaceName(tile.space.id) : apps.length ? apps.join(", ") : "Empty")
        width: Math.min(implicitWidth, tile.space.w * tile.s)
        elide: Text.ElideRight
        color: tile.shown ? Theme.text : Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: tile.shown ? Font.DemiBold : Font.Medium }
    }
}
