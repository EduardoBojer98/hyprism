import Quickshell.Widgets
import QtQuick

// Dock part: one widget (Config.dock.widgets, names in Theme.dockWidgets). A live app icon: its reading fills the whole
// tile (dock/<id>.qml, a DockBody), and this frame gives it the size, hover, press, badge and keys of an app icon.
// What a widget reads only runs while it is on the dock. Used by Dock.qml, which passes itself in as `dock`.
Item {
    id: w
    transform: Translate { x: dock.magnify && !dock.vertical ? dock.push(w) : 0; y: dock.magnify && dock.vertical ? dock.push(w) : 0 }   // magnify: make room
    required property var dock
    required property string modelData            // the widget's id
    readonly property Item body: loader.item
    readonly property real mid: (dock.vertical ? height : width) / 2
    readonly property real s: dock.iconSize
    readonly property real radius: tile.radius    // for the focus ring
    // one of its options (Settings > Dock, Edit): the saved value, else the option's default
    function opt(k) {
        const o = (Theme.dockWidgets[modelData]?.options ?? []).find(x => x.key === k)
        return Config.dock.widgetOptions?.[modelData]?.[k] ?? o?.def ?? o?.values?.[0]
    }
    // an empty widget (nothing playing) leaves no gap: Dock's grid skips items without width
    visible: body?.shown ?? false
    width: visible ? (dock.vertical ? dock.cellCross : dock.slot) : 0
    height: visible ? (dock.vertical ? dock.slot : dock.cellCross) : 0

    activeFocusOnTab: visible
    Keys.onPressed: e => dock.key(e, w, () => w.body?.primary(), () => w.body?.secondary())
    FocusRing {}

    Item {
        id: tile
        readonly property bool lit: area.containsMouse || w.activeFocus
        readonly property real radius: dock.shape === "block" ? 0 : Math.round(w.s * 0.27)
        anchors.centerIn: parent
        // in line with the app icons, which sit a little off the edge for their open-app mark
        anchors.horizontalCenterOffset: dock.vertical ? -3 * dock.sign : 0
        anchors.verticalCenterOffset: dock.vertical ? 0 : -3 * dock.sign
        width: w.s; height: w.s
        transformOrigin: dock.edgeOrigin
        // hover like an app icon: lift (off the edge) or grow (from the edge); press: a small give
        property real raise: dock.hoverStyle === "lift" && lit && Theme.moves ? -6 * dock.sign : 0
        transform: Translate { x: dock.vertical ? tile.raise : 0; y: dock.vertical ? 0 : tile.raise }
        Behavior on raise { NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
        scale: (area.pressed ? Theme.pressScale : dock.hoverStyle === "grow" && tile.lit && Theme.moves ? 1.14 : 1) * (dock.magnify ? dock.swell(w) : 1)
        Behavior on scale { enabled: !dock.magnify; NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

        ClippingRectangle {   // the reading fills the tile up to its rounded edge
            anchors.fill: parent
            radius: tile.radius
            // look "none" has no island behind it: a solid tile, so it reads on any wallpaper
            color: Qt.tint(dock.look === "none" ? Theme.surfaceColor : "transparent", Qt.alpha(dock.ink, tile.lit ? 0.15 : 0.08))
            Behavior on color { ColorAnimation { duration: Theme.anim } }
            Loader {
                id: loader
                anchors.fill: parent
                Component.onCompleted: setSource("dock/" + w.modelData + ".qml", { w: w })
            }
        }
        Rectangle {   // the rim, over the reading
            anchors.fill: parent
            radius: tile.radius
            color: "transparent"
            border { width: 1; color: w.body?.alert ? Theme.error : dock.look === "none" ? Theme.stroke : Qt.alpha(dock.ink, tile.lit ? 0.28 : 0.13) }
        }
        Rectangle {   // a count in the corner, cut out of the tile by a rim of the dock's own colour
            readonly property string text: w.body?.badge ?? ""
            visible: text !== ""
            anchors { right: parent.right; top: parent.top; rightMargin: -4; topMargin: -4 }
            height: Math.round(Math.max(16, w.s * 0.36)); width: Math.max(height, count.implicitWidth + 9)
            radius: dock.shape === "block" ? 0 : height / 2
            color: w.body?.badgeTone ?? Theme.accent
            border { width: 2; color: dock.ds.fill === "ink" ? Theme.text : Theme.surfaceColor }
            Text {
                id: count
                anchors.centerIn: parent
                text: parent.text
                color: Themes.textOn(String(parent.color), Theme.c)
                font { family: Theme.font; pixelSize: Math.round(parent.height * 0.6); weight: Font.Bold; features: { "tnum": 1 } }
            }
        }
    }
    MouseArea {
        id: area
        Accessible.role: Accessible.Button
        Accessible.name: w.body?.tip ?? "Widget"
        Accessible.onPressAction: w.body?.primary()
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onContainsMouseChanged: dock.hovering(w, w.body?.tip ?? "", containsMouse)
        onClicked: mouse => { if (mouse.button === Qt.RightButton) w.body?.secondary(); else w.body?.primary() }
        onWheel: wheel => w.body?.scrolled(wheel.angleDelta.y)
    }
    // the tooltip follows a reading that changes while the pointer is on it
    Connections { target: w.body; function onTipChanged() { if (area.containsMouse) dock.hovering(w, w.body.tip, true) } }

    // hover motion: `kick` runs 0 -> 1 each time the pointer arrives (one-shot moves); `w.lit` holds while it stays
    readonly property bool lit: tile.lit && Theme.moves
    property real kick: 1
    onLitChanged: if (lit) kicker.restart()
    NumberAnimation { id: kicker; target: w; property: "kick"; from: 0; to: 1; duration: Theme.pulse; easing.type: Theme.easing }

    // a panel opened from a widget appears beside it
    function beside() { Anchor.take(w, dock.edge, dock.origin()) }
}
