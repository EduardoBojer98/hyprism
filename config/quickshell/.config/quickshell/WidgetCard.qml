import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "WidgetGrid.js" as Grid
import "WidgetSums.js" as Sums

// One tile of a WidgetBoard: the ground with the widget's light on it, the place in the grid, the way in, and the editing
// on top of it. What it shows is widgets/<id>.qml (a WidgetBody), kept loaded; it reads only while it can be seen.
Item {
    id: card
    required property string modelData          // the widget's id
    required property int index
    required property var panel
    readonly property string id_: modelData
    readonly property string size: Grid.sizeOf(panel.list.find(k => Grid.idOf(k) === id_) ?? ":2x2")
    readonly property var cell: panel.grid.cells[id_] ?? { x: 0, y: 0, w: 1, h: 1 }
    readonly property var info: Widgets.all[id_]
    readonly property Item body: loader.item
    readonly property bool dragging: panel.dragged === id_
    readonly property bool sizing: panel.sized === id_
    readonly property bool picked: panel.editing && panel.picked === id_
    readonly property real radius: Theme.radiusPanel
    readonly property real step: panel.unit + panel.gap
    property real dragX: 0
    property real dragY: 0
    z: dragging ? 2 : sizing ? 1 : 0
    x: dragging ? dragX : cell.x * step
    y: dragging ? dragY : cell.y * step
    width: cell.w * step - panel.gap
    height: cell.h * step - panel.gap
    Behavior on width { enabled: Theme.moves && panel.editing; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    Behavior on height { enabled: Theme.moves && panel.editing; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    // moving over for another tile, and landing after a drag
    Behavior on x { enabled: Theme.moves && panel.editing && !card.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    Behavior on y { enabled: Theme.moves && panel.editing && !card.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }

    readonly property real here: panel.arrived(cell.y + cell.x / 2)
    opacity: Theme.moves ? Math.min(1, here * 2) : here
    transform: Translate { x: Theme.moves ? (1 - card.here) * (panel.atRight ? 1 : -1) * panel.column * 0.6 : 0 }
    scale: dragging ? 1.04 : over.hovered && !panel.editing && opens && Theme.moves ? 1.012 : 1
    readonly property bool opens: (body?.opens ?? "") !== ""
    HoverHandler { id: over }
    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

    activeFocusOnTab: panel.editing || opens
    Accessible.role: Accessible.Button
    Accessible.name: panel.editing ? info.name + ", " + Widgets.sizeName(size) + ". Enter opens its settings, arrows move it, plus and minus change its size, Delete removes it" : body?.opens || info.name
    Accessible.focusable: true
    Accessible.onPressAction: press()
    function press() { if (panel.editing) panel.picked = id_; else if (body?.opens) body.go() }
    Keys.onPressed: e => {
        if (!card.activeFocus) return
        if (dragging || sizing) { if (e.key === Qt.Key_Escape) { quit = true; panel.forget() } e.accepted = true; return }
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) press()
        else if (!panel.editing) return
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) Widgets.nudge(id_, -1)
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) Widgets.nudge(id_, 1)
        else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal) Widgets.stepSize(id_, 1)
        else if (e.key === Qt.Key_Minus) Widgets.stepSize(id_, -1)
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
        Shape {   // the widget's light, from its upper corner; stronger under the pointer
            anchors.fill: parent
            visible: card.body !== null && !card.body.full
            opacity: over.hovered && !panel.editing ? 1 : 0.78
            Behavior on opacity { NumberAnimation { duration: Theme.anim } }
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: card.width * 0.92; centerY: 0; focalX: centerX; focalY: centerY
                    centerRadius: Math.max(card.width, card.height) * 1.05
                    GradientStop { position: 0; color: Qt.alpha(card.body?.tone ?? Theme.accent, Theme.light ? 0.34 : 0.46) }
                    GradientStop { position: 0.45; color: Qt.alpha(card.body?.tone ?? Theme.accent, Theme.light ? 0.13 : 0.16) }
                    GradientStop { position: 1; color: Qt.alpha(card.body?.tone ?? Theme.accent, 0.04) }
                }
                PathRectangle { width: card.width; height: card.height }
            }
        }
        MouseArea {   // the tile itself, under its own controls
            anchors.fill: parent
            enabled: !panel.editing
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: card.opens ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: m => { if (m.button === Qt.RightButton) panel.edit(); else if (card.opens) card.body.go() }
            Accessible.ignored: true
            Rectangle { anchors.fill: parent; color: Theme.fill; opacity: card.opens && parent.containsMouse ? 0.4 : 0; Behavior on opacity { NumberAnimation { duration: Theme.anim } } }
        }
        Loader {
            id: loader
            anchors.fill: parent
            enabled: !panel.editing
            opacity: panel.editing && !card.picked && !card.dragging ? 0.72 : 1   // steps back behind the editing buttons
            Behavior on opacity { NumberAnimation { duration: Theme.anim } }
            Component.onCompleted: setSource("widgets/" + card.id_ + ".qml", { card: card })
        }
    }
    Rectangle {   // the rim
        anchors.fill: parent
        radius: card.radius
        color: "transparent"
        border { width: card.picked ? 2.5 : panel.editing ? 1.5 : Theme.line; color: panel.editing && (card.picked || grip.containsMouse || card.dragging || card.sizing) ? Theme.accent : panel.editing || !(card.body?.full ?? false) ? Theme.strokeStrong : Theme.stroke }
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
        onPressed: m => card.begin(grip, m)
        onPositionChanged: m => { if (pressed) card.pull(grip, m, false) }
        onReleased: if (card.dragging) panel.drop(); else if (!card.quit) panel.picked = card.id_
        onCanceled: panel.forget()
    }
    // dragging: the whole tile moves it, its lower right corner resizes it. Escape lets go and changes nothing
    property point from                 // where it was taken, on the board
    property rect start                 // its cells then
    property bool quit: false
    function begin(area, m) { quit = false; from = area.mapToItem(card.parent, m.x, m.y); start = Qt.rect(cell.x, cell.y, cell.w, cell.h); forceActiveFocus() }
    function pull(area, m, resize) {
        if (quit) return
        if (!dragging && !sizing) {
            const p = area.mapToItem(card.parent, m.x, m.y)
            if (Math.abs(p.x - from.x) + Math.abs(p.y - from.y) < 8) return
            dragX = x; dragY = y
            panel.grab(card)
            if (resize) panel.sized = id_; else panel.dragged = id_
        }
        panel.point(area, m.x, m.y)
    }
    function follow(px, py) {   // the pointer on the board
        const dx = (px - from.x) / step, dy = (py - from.y) / step
        let to
        if (dragging) {
            dragX = (start.x + dx) * step; dragY = (start.y + dy) * step
            to = Grid.place(panel.draft, id_, start.x + dx, start.y + dy, Widgets.columns)
        } else {
            const s = Sums.nearest(info.sizes, start.width + dx, start.height + dy, Widgets.columns - start.x)
            const left = Math.min(start.x, Widgets.columns - Grid.span(s)[0])   // wider than its place: it grows to the left
            const w = (start.x + start.width + dx - left) * step - panel.gap, h = (start.height + dy) * step - panel.gap
            panel.frame = Qt.rect(left * step, start.y * step, Math.max(panel.unit / 2, Math.min(w, panel.width - left * step)), Math.max(panel.unit / 2, h))
            to = Grid.place(panel.draft.map(k => Grid.idOf(k) === id_ ? id_ + ":" + s : k), id_, left, start.y, Widgets.columns)
        }
        if (to.join() !== panel.draft.join()) panel.draft = to
    }
    component Corner: Rectangle {   // a round button on the tile's corner, on its own ground
        id: corner
        property string glyph
        property string label
        property int cursor: Qt.PointingHandCursor
        property alias area: hit
        property bool wasHeld: false       // the drag that ends is not a click
        signal pressed(var m)
        signal moved(var m)
        signal released()
        signal canceled()
        signal clicked()
        visible: panel.editing
        width: Math.max(32, Theme.hit); height: width; radius: width / 2
        scale: Math.min(1 / panel.scale, (card.width + Theme.spaceS * 2) / 2 / width)   // full size on the smaller board in Settings too, as long as two fit side by side
        color: hit.containsMouse || hit.pressed ? Theme.accent : Theme.surfaceColor
        border { width: 1; color: Theme.strokeStrong }
        CenteredGlyph { text: corner.glyph; color: hit.containsMouse || hit.pressed ? Theme.accentText : Theme.text }
        MouseArea {
            id: hit
            anchors { fill: parent; margins: -Theme.spaceXs }
            hoverEnabled: true
            preventStealing: true
            cursorShape: corner.cursor
            onPressed: m => { corner.wasHeld = false; corner.pressed(m) }
            onPositionChanged: m => { if (pressed) corner.moved(m) }
            onReleased: { corner.wasHeld = card.sizing; corner.released() }
            onCanceled: corner.canceled()
            onClicked: if (!corner.wasHeld) corner.clicked()
            Accessible.role: Accessible.Button
            Accessible.name: corner.label
        }
        ToolTipText { shown: hit.containsMouse && !hit.pressed; text: corner.label }
    }
    Corner {
        anchors { left: parent.left; top: parent.top; margins: -Theme.spaceS }
        glyph: "\u{F0374}"; label: "Remove " + card.info.name
        onClicked: Widgets.remove(card.id_)
    }
    Corner {
        anchors { right: parent.right; top: parent.top; margins: Theme.spaceS }   // inside: clear of the corner of the tile above
        glyph: "\u{F03EB}"; label: "Edit " + card.info.name
        onClicked: panel.picked = card.id_
    }
    Rectangle {   // while its corner is dragged: the size it will be
        visible: card.sizing
        anchors.centerIn: parent
        width: said.implicitWidth + Theme.spaceL * 2; height: said.implicitHeight + Theme.spaceS * 2; radius: height / 2
        color: Theme.accent
        WidgetLabel { id: said; anchors.centerIn: parent; look: "title"; text: Widgets.sizeName(card.size); color: Theme.accentText }
    }
    Corner {   // drag it to a size, or click it for the next one
        visible: panel.editing && card.info.sizes.length > 1
        opacity: card.sizing ? 0 : 1   // the outline carries it then
        anchors { right: parent.right; bottom: parent.bottom; margins: -Theme.spaceS }
        glyph: "\u{F0E75}"; label: Widgets.sizeName(card.size) + ": drag to resize, click for the next size"
        cursor: Qt.SizeFDiagCursor
        onPressed: m => card.begin(area, m)
        onMoved: m => card.pull(area, m, true)
        onReleased: if (card.sizing) panel.drop()
        onCanceled: panel.forget()
        onClicked: if (!card.quit) Widgets.nextSize(card.id_)
    }
}
