import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import "WidgetGrid.js" as Grid

// One tile of the widget panel: the ground, the place in the grid, the way in, and the editing on top of it.
// What it shows is widgets/<id>.qml (a WidgetBody), kept loaded; it reads only while the panel is open.
Item {
    id: card
    required property string modelData          // the widget's id
    required property int index
    required property var panel
    readonly property string id_: modelData
    readonly property string size: Grid.sizeOf(panel.list.find(k => Grid.idOf(k) === id_) ?? ":m")
    readonly property var cell: panel.grid.cells[id_] ?? { x: 0, y: 0, w: 1, h: 1 }
    readonly property var info: Widgets.all[id_]
    readonly property Item body: loader.item
    readonly property bool dragging: panel.dragged === id_
    readonly property real radius: Theme.radiusPanel
    readonly property real step: panel.unit + panel.gap
    property real dragX: 0
    property real dragY: 0
    z: dragging ? 2 : 0
    x: dragging ? dragX : cell.x * step
    y: dragging ? dragY : cell.y * step
    width: cell.w * step - panel.gap
    height: cell.h * step - panel.gap
    // moving over for another tile, and landing after a drag
    Behavior on x { enabled: Theme.moves && panel.editing && !card.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    Behavior on y { enabled: Theme.moves && panel.editing && !card.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }

    readonly property real here: panel.arrived(cell.y * 2 + cell.x)
    opacity: Theme.moves ? Math.min(1, here * 2) : here
    transform: Translate { x: Theme.moves ? (1 - card.here) * (panel.atRight ? 1 : -1) * panel.column * 0.6 : 0 }
    scale: dragging ? 1.04 : 1
    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

    activeFocusOnTab: panel.editing || (body?.opens ?? "") !== ""
    Accessible.role: Accessible.Button
    Accessible.name: panel.editing ? info.name + ", " + Widgets.sizeNames[size] + ". Arrows move it, Enter changes its size, Delete removes it" : body?.opens || info.name
    Accessible.focusable: true
    Accessible.onPressAction: press()
    function press() { if (panel.editing) Widgets.nextSize(id_); else if (body?.opens) body.go() }
    Keys.onPressed: e => {
        if (!card.activeFocus) return
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) press()
        else if (!panel.editing) return
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) Widgets.nudge(id_, -1)
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) Widgets.nudge(id_, 1)
        else if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) Widgets.remove(id_)
        else return
        e.accepted = true
    }

    RectangularShadow {
        visible: Theme.depth === "soft" || Theme.depth === "glow"
        anchors.fill: parent
        offset.y: card.dragging ? 14 : 5
        blur: card.dragging ? 34 : 20
        spread: -3
        radius: card.radius
        color: Theme.shadow
    }
    ClippingRectangle {
        anchors.fill: parent
        radius: card.radius
        color: card.body?.ground ?? Theme.glassStrong
        MouseArea {   // the tile itself, under its own controls
            anchors.fill: parent
            enabled: (card.body?.opens ?? "") !== "" && !panel.editing
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: card.body.go()
            Accessible.ignored: true
            Rectangle { anchors.fill: parent; color: Theme.fill; opacity: parent.enabled && parent.containsMouse ? 0.6 : 0; Behavior on opacity { NumberAnimation { duration: Theme.anim } } }
        }
        Loader {
            id: loader
            anchors.fill: parent
            enabled: !panel.editing
            opacity: panel.editing ? 0.4 : 1   // steps back behind the editing buttons
            Behavior on opacity { NumberAnimation { duration: Theme.anim } }
            Component.onCompleted: setSource("widgets/" + card.id_ + ".qml", { card: card })
        }
    }
    Rectangle {   // the rim
        anchors.fill: parent
        radius: card.radius
        color: "transparent"
        border { width: panel.editing ? 1.5 : Theme.line; color: panel.editing && (grip.containsMouse || card.dragging) ? Theme.accent : Theme.strokeStrong }
    }
    FocusRing {}

    MouseArea {   // editing: the whole tile is the handle
        id: grip
        anchors.fill: parent
        visible: panel.editing
        hoverEnabled: true
        cursorShape: card.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        preventStealing: true
        Accessible.ignored: true
        property point from
        property string passed: ""
        onPressed: mouse => { from = Qt.point(mouse.x, mouse.y); card.forceActiveFocus() }
        onPositionChanged: mouse => {
            if (!pressed) return
            const p = mapToItem(card.parent, mouse.x, mouse.y)
            if (!card.dragging) {
                if (Math.abs(mouse.x - from.x) + Math.abs(mouse.y - from.y) < 8) return
                card.dragX = card.x; card.dragY = card.y
                panel.draft = Widgets.saved.slice()
                panel.dragged = card.id_
            }
            card.dragX = p.x - from.x; card.dragY = p.y - from.y
            // over another tile: take its place
            const cx = Math.floor(p.x / card.step), cy = Math.floor(p.y / card.step)
            const over = Object.keys(panel.grid.cells).find(id => { const c = panel.grid.cells[id]; return cx >= c.x && cx < c.x + c.w && cy >= c.y && cy < c.y + c.h })
            if (over && over !== card.id_ && over !== passed) panel.draft = Grid.move(panel.draft, card.id_, over)
            passed = over ?? ""   // once per tile: it may still lie under the pointer after the move
        }
        onReleased: if (card.dragging) panel.drop()
        onCanceled: if (card.dragging) panel.drop()
    }
    component Corner: Rectangle {   // a round button on the tile's corner, on its own ground
        id: corner
        property string glyph
        property string label
        signal clicked()
        visible: panel.editing
        width: Math.max(28, Theme.hit); height: width; radius: width / 2
        color: hit.containsMouse ? Theme.text : Theme.surfaceColor
        border { width: 1; color: Theme.strokeStrong }
        Text { anchors.centerIn: parent; text: corner.glyph; color: hit.containsMouse ? Theme.surfaceColor : Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: corner.clicked(); Accessible.role: Accessible.Button; Accessible.name: corner.label }
        ToolTipText { shown: hit.containsMouse; text: corner.label }
    }
    Corner {
        anchors { left: parent.left; top: parent.top; margins: -Theme.spaceXs }
        glyph: "\u{F0374}"; label: "Remove " + card.info.name
        onClicked: Widgets.remove(card.id_)
    }
    Corner {
        visible: panel.editing && card.info.sizes.length > 1
        anchors { right: parent.right; bottom: parent.bottom; margins: -Theme.spaceXs }
        glyph: "\u{F0A68}"; label: Widgets.sizeNames[card.size] + ": change the size"
        onClicked: Widgets.nextSize(card.id_)
    }
}
