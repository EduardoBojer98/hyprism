import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// One window in Mission Control: its picture, its app's icon on the lower edge and its name under it. It flies between
// its real place on the screen and its place in the rows (MissionControl.boxes) as MissionControl.t goes 0 to 1.
Item {
    id: slot
    required property string modelData     // the window's address
    property point origin                  // the rows' corner, in the desktop's coordinates
    readonly property var mc: MissionControl
    readonly property var box: mc.boxes[modelData] ?? { client: { address: "", class: "", title: "", at: [0, 0], size: [1, 1], workspace: { id: 0, name: "" } }, index: -1, x: 0, y: 0, w: 1, h: 1 }
    readonly property var c: box.client
    readonly property var entry: DesktopEntries.heuristicLookup(c.class)
    readonly property bool chosen: mc.selected === box.index
    readonly property bool lit: chosen && !area.drag.active && mc.landed   // rings and names wait for the windows to land
    readonly property string shape: c.size.join("x") + " " + c.workspace.id
    readonly property bool onScreen: c.workspace.id === mc.mon?.ws

    // its place in the rows; once landed a change (a filter, a closed window) glides
    property real gx: box.x
    property real gy: box.y
    property real gw: box.w
    property real gh: box.h
    component Glide: NumberAnimation { duration: Theme.anim; easing.type: Theme.easing }
    Behavior on gx { enabled: slot.mc.landed && Theme.moves; Glide {} }
    Behavior on gy { enabled: slot.mc.landed && Theme.moves; Glide {} }
    Behavior on gw { enabled: slot.mc.landed && Theme.moves; Glide {} }
    Behavior on gh { enabled: slot.mc.landed && Theme.moves; Glide {} }

    // f: 0 where the window really is on screen, 1 in its place in the rows
    readonly property real f: mc.flies && onScreen ? mc.t : 1
    x: (c.at[0] - origin.x) * (1 - f) + gx * f
    y: (c.at[1] - origin.y) * (1 - f) + gy * f
    width: gw; height: gh
    transformOrigin: Item.TopLeft
    scale: onScreen ? c.size[0] / Math.max(1, gw) * (1 - f) + f : 0.94 + 0.06 * mc.t
    opacity: onScreen && mc.flies ? Math.min(1, mc.t * 8) : mc.t
    z: area.drag.active ? 10 : chosen ? 1 : 0

    Item {
        id: tile
        width: slot.width; height: slot.height
        // a drag shrinks it to about a desktop thumbnail
        scale: area.drag.active ? 0.3 : area.pressed ? 0.985 : 1
        opacity: area.drag.active ? 0.85 : 1
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        // a drop that missed glides back into place instead of jumping
        Behavior on x { enabled: !area.drag.active; Glide {} }
        Behavior on y { enabled: !area.drag.active; Glide {} }
        Drag.active: area.drag.active
        Drag.hotSpot { x: width / 2; y: height / 2 }

        RectangularShadow {   // drawn from its shape, so a playing window doesn't blur a new one every frame
            anchors.fill: parent
            radius: Theme.radiusSmall
            offset.y: 10
            blur: 28
            color: Theme.shadow
        }
        ClippingRectangle {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: Theme.surfaceColor
            ScreencopyView {
                id: shot
                anchors.fill: parent
                readonly property QtObject target: slot.mc.toplevel(slot.modelData)   // typed: only a real change restarts the picture (see DockWindow)
                captureSource: target
                live: slot.lit && slot.onScreen   // only the one you're on plays; elsewhere a window isn't drawn, so its last picture stays
                onHasContentChanged: if (hasContent && slot.onScreen) slot.mc.pictured()
            }
            Connections {   // it changed shape or workspace: picture it again, a few times, as it can take a moment to draw itself
                target: slot
                function onShapeChanged() { if (slot.mc.landed) { again.left = 3; again.restart() } }
            }
            Timer { id: again; property int left; interval: 400; onTriggered: { shot.captureFrame(); if (--left > 0) restart() } }
        }
        Rectangle {   // the edge: a hairline, or the ring round the chosen one just outside it
            anchors { fill: parent; margins: slot.lit ? -5 : 0 }
            radius: Theme.radiusSmall + (slot.lit && Theme.radiusSmall > 0 ? 5 : 0)
            color: "transparent"
            border { width: slot.lit ? 3 : 1; color: slot.lit ? Theme.selected : Theme.strokeStrong }
        }
        MouseArea {
            id: area
            Accessible.role: Accessible.Button
            Accessible.name: (slot.entry?.name ?? slot.c.class) + ", workspace " + slot.c.workspace.name
            Accessible.description: slot.c.title
            Accessible.onPressAction: slot.mc.focusWindow(slot.c)
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            drag.target: tile
            drag.threshold: 12
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onPositionChanged: if (!drag.active && slot.mc.landed) slot.mc.selected = slot.box.index   // not onEntered: a resting pointer picks nothing
            onPressed: mouse => { if (mouse.button === Qt.LeftButton) slot.mc.dragging = slot.c }
            onReleased: mouse => {
                if (mouse.button === Qt.MiddleButton) { slot.mc.closeWindow(slot.c); return }
                if (drag.active) tile.Drag.drop()
                else if (containsMouse) slot.mc.focusWindow(slot.c)
                tile.x = 0; tile.y = 0
            }
        }
        IconImage {   // which app, on the lower edge: it reads at any size, and before there is a picture
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.bottom }
            implicitSize: Math.min(Theme.iconApp, slot.height * 0.5)
            source: Quickshell.iconPath(slot.entry?.icon ?? "", "application-x-executable")
            opacity: slot.mc.t
        }
        Rectangle {   // close, on the chosen window
            anchors { right: parent.right; top: parent.top; margins: -Theme.spaceM }
            width: 30; height: 30; radius: Theme.radius === 0 ? 0 : 15
            visible: slot.lit
            color: closeArea.containsMouse ? Theme.error : Theme.raised
            border { width: 1; color: Theme.strokeStrong }
            Text { anchors.centerIn: parent; text: "\u{F0156}"; color: closeArea.containsMouse ? Theme.errorText : Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
            MouseArea { id: closeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        Accessible.role: Accessible.Button; Accessible.name: "Close " + (slot.entry?.name ?? slot.c.title)
                        Accessible.onPressAction: slot.mc.closeWindow(slot.c)
                        onClicked: slot.mc.closeWindow(slot.c) }
        }
    }

    Row {   // its name (the chosen one: its title), and its workspace when every window is shown
        anchors { top: parent.bottom; topMargin: Theme.iconLarge - Theme.spaceXs; horizontalCenter: parent.horizontalCenter }
        spacing: Theme.spaceXs + 2
        opacity: area.drag.active ? 0 : slot.mc.t
        Rectangle {
            visible: slot.mc.everything && slot.mc.spaces.length > 1
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(height, num.implicitWidth + Theme.spaceS); height: 20
            radius: Theme.radius === 0 ? 0 : 10
            color: slot.onScreen ? Theme.accent : Theme.fillActive
            Text { id: num; anchors.centerIn: parent; text: slot.c.workspace.name; color: slot.onScreen ? Theme.accentText : Theme.text
                   font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold; features: { "tnum": 1 } } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.max(120, slot.width - 40))
            text: slot.lit && slot.c.title ? slot.c.title : slot.entry?.name ?? slot.c.class
            elide: Text.ElideRight
            color: slot.lit ? Theme.text : Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: slot.lit ? Font.DemiBold : Font.Medium }
        }
    }
}
