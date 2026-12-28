import QtQuick
import "WidgetGrid.js" as Grid
import "WidgetSums.js" as Sums

// One block of the Control Center (ControlCenterGrid.qml): its place, its shape in this layout, what it holds, and the
// editing on top of it. Editing by mouse: drag it to move it, the corner to resize it, the minus takes it off. By keyboard:
// the arrows move it, + and - resize it, Delete takes it off, Enter picks it (Settings then shows its sizes).
Item {
    id: cell
    required property string modelData          // the block's id
    required property var grid
    property var host: null
    readonly property string id_: modelData
    readonly property var it: ControlCenter.info(id_)
    readonly property string size: Grid.sizeOf(grid.list.find(k => Grid.idOf(k) === id_) ?? ":1x1")
    readonly property var at: grid.packed.cells[id_] ?? { x: 0, y: 0, w: 1, h: 1 }
    readonly property bool dragging: grid.dragged === id_
    readonly property bool sizing: grid.sized === id_
    readonly property bool picked: grid.editing && host?.picked === id_
    readonly property bool hasFocus: activeFocus || (content.item?.activeFocus ?? false)
    readonly property real rowStep: grid.row + grid.rowGap
    readonly property string layout: ControlCenter.layout
    readonly property bool lit: it.kind === "tile" && ControlCenter.isOn(id_)
    // orbs: circles and pills; tiles: square corners that turn round when it is on
    readonly property real radius: Theme.radius === 0 ? 0 : layout === "rows" ? Theme.radiusSmall
        : layout === "orbs" ? (at.w > 1 && at.h > 1 ? Theme.radiusPanel : Math.min(width, height) / 2)
        : layout === "tiles" && lit ? (at.w > 1 && at.h > 1 ? Theme.radiusPanel : Math.min(width, height) / 2) : Theme.radius - 2
    property real dragX: 0
    property real dragY: 0

    z: dragging ? 3 : activeFocus || picked ? 2 : 0
    x: dragging ? dragX : at.x * grid.step
    y: dragging ? dragY : at.y * rowStep + (grid.from === null || at.y > grid.from.y ? grid.pushed : 0)
    width: at.w * grid.step - grid.gap
    height: at.h * rowStep - grid.rowGap
    Behavior on x { enabled: Theme.moves && grid.editing && !cell.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    Behavior on y { enabled: Theme.moves && grid.editing && !cell.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    Behavior on width { enabled: Theme.moves && grid.editing; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    Behavior on height { enabled: Theme.moves && grid.editing; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
    readonly property bool under: grid.covered >= 0 && at.x < grid.covered + 4 && at.x + at.w > grid.covered   // Shelf: the list lies here
    opacity: under ? 1 - grid.p : 1
    enabled: !under
    scale: dragging ? 1.04 : 1
    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.easing } }

    function takeFocus() { (grid.editing ? cell : content.item)?.forceActiveFocus() }
    function pick() { if (host) host.picked = id_ }
    function takeOff() {
        const ids = grid.list.map(k => Grid.idOf(k)), i = ids.indexOf(id_), next = ids[i + 1] ?? ids[i - 1]
        if (activeFocus && next) grid.block(next)?.takeFocus()
        ControlCenter.remove(id_)
    }
    activeFocusOnTab: grid.editing
    Accessible.role: Accessible.Button
    Accessible.name: it.label + ", " + ControlCenter.sizeName(size) + ". Arrows move it, plus and minus resize it, Delete takes it off"
    Accessible.ignored: !grid.editing
    Accessible.focusable: grid.editing
    Accessible.onPressAction: pick()
    Keys.onPressed: e => {
        if (!grid.editing || !activeFocus) return
        if (dragging || sizing) { if (e.key === Qt.Key_Escape) { quit = true; grid.forget() } e.accepted = true; return }
        if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) ControlCenter.nudge(id_, -1)
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) ControlCenter.nudge(id_, 1)
        else if (e.key === Qt.Key_Plus || e.key === Qt.Key_Equal) ControlCenter.stepSize(id_, 1)
        else if (e.key === Qt.Key_Minus) ControlCenter.stepSize(id_, -1)
        else if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) takeOff()
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) pick()
        else return
        e.accepted = true
    }

    Loader {
        id: content
        anchors.fill: parent
        enabled: !grid.editing
        opacity: ControlCenter.available(cell.id_) ? 1 : 0.45   // the editor also shows what is not there now
        sourceComponent: ({ slider: slider, media: media, power: power })[cell.it.kind] ?? tile
    }
    Component { id: tile; ControlCenterTileBlock { host: cell.host; blockId: cell.id_; it: cell.it; wide: cell.at.w > 1; full: cell.at.w > 3; square: cell.at.w > 1 && cell.at.h > 1; radius: cell.radius } }
    Component { id: media; ControlCenterMedia { square: cell.at.h > 1; radius: cell.radius } }
    Component {
        id: slider
        ControlCenterLevel {
            host: cell.host
            look: cell.layout === "rows" ? "line" : cell.layout === "tiles" && !upright ? "track" : "fill"
            upright: cell.at.h > cell.at.w
            radius: cell.radius
            label: cell.it.label
            icon: cell.it.glyph
            hint: cell.id_ === "screen" ? "" : ControlCenter.levelOf(cell.id_) === 0 ? "Unmute" : "Mute"
            value: ControlCenter.levelOf(cell.id_)
            expandable: true
            isExpanded: cell.host?.expanded === cell.it.list
            onMoved: v => ControlCenter.setLevel(cell.id_, v)
            onIconClicked: ControlCenter.mute(cell.id_)
            onExpand: cell.host.toggleExpanded(cell.it.list)
        }
    }
    Component {
        id: power
        ControlCenterSegmented {
            options: ["Silent", "Balanced", "Performance"]
            glyphs: cell.at.w < 4 ? ["\u{F0F86}", "\u{F0F85}", "\u{F04C5}"] : []
            current: PowerMode.profile
            accessibleName: "Power mode"
            radius: cell.radius
            onPicked: i => PowerMode.set(i)
        }
    }
    // the list opened beside the grid belongs to this one
    Rectangle {
        visible: grid.opens === "side" && grid.want !== "" && grid.source === cell.id_
        anchors { fill: parent; margins: -2 }
        radius: cell.radius + 2
        color: "transparent"
        border { width: 2; color: Theme.accent }
    }

    // ---- editing ----
    Rectangle {
        visible: grid.editing
        anchors.fill: parent
        radius: cell.radius
        color: "transparent"
        border { width: cell.picked || cell.activeFocus ? 2 : 1; color: cell.picked || cell.activeFocus || cell.dragging || grip.containsMouse ? Theme.accent : Theme.strokeStrong }
    }
    MouseArea {
        id: grip
        anchors.fill: parent
        visible: grid.editing
        hoverEnabled: true
        preventStealing: true
        cursorShape: cell.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        Accessible.ignored: true
        onPressed: m => { cell.begin(grip, m); cell.pick() }
        onPositionChanged: m => { if (pressed) cell.pull(grip, m, false) }
        onReleased: if (cell.dragging) grid.drop()
        onCanceled: grid.forget()
    }
    // dragging, as in the widget panel: the whole block moves it, its lower right corner resizes it. Escape changes nothing
    property point from                 // where it was taken, on the grid
    property rect start                 // its cells then
    property bool quit: false
    function begin(area, m) { quit = false; from = area.mapToItem(cell.parent, m.x, m.y); start = Qt.rect(at.x, at.y, at.w, at.h); forceActiveFocus() }
    function pull(area, m, resize) {
        if (quit) return
        const p = area.mapToItem(cell.parent, m.x, m.y), dx = (p.x - from.x) / grid.step, dy = (p.y - from.y) / rowStep
        if (!dragging && !sizing) {
            if (Math.abs(p.x - from.x) + Math.abs(p.y - from.y) < 8) return
            dragX = x; dragY = y
            grid.draft = ControlCenter.saved.slice()
            if (resize) grid.sized = id_; else grid.dragged = id_
        }
        let to
        if (dragging) {
            dragX = (start.x + dx) * grid.step; dragY = (start.y + dy) * rowStep
            to = ControlCenter.placed(grid.draft, id_, size, start.x + dx, start.y + dy)
        } else {
            const s = Sums.nearest(ControlCenter.sizesOf(id_), start.width + dx, start.height + dy, grid.columns - start.x)
            const left = Math.min(start.x, grid.columns - Grid.span(s)[0])   // wider than its place: it grows to the left
            const w = (start.x + start.width + dx - left) * grid.step - grid.gap, h = (start.height + dy) * rowStep - grid.rowGap
            grid.frameRadius = radius
            grid.frame = Qt.rect(left * grid.step, start.y * rowStep, Math.max(grid.step / 2, Math.min(w, grid.blocksWidth - left * grid.step)), Math.max(grid.row / 2, h))
            to = ControlCenter.placed(grid.draft, id_, s, left, start.y)
        }
        if (to.join() !== grid.draft.join()) grid.draft = to
    }
    component Corner: Rectangle {
        property string glyph
        visible: grid.editing && !cell.dragging
        width: Theme.hit ? 32 : 22; height: width; radius: width / 2
        color: Theme.surfaceColor
        border { width: 1; color: Theme.strokeStrong }
        CenteredGlyph { text: parent.glyph; color: Theme.text; size: Theme.glyphS }
    }
    Corner {
        x: -5; y: -5
        glyph: "\u{F0374}"
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cell.takeOff(); Accessible.role: Accessible.Button; Accessible.name: "Take " + cell.it.label + " off"; Accessible.onPressAction: cell.takeOff() }
    }
    Corner {   // drag it to a size, or click it for the next one
        visible: grid.editing && !cell.dragging && ControlCenter.sizesOf(cell.id_).length > 1
        opacity: cell.sizing ? 0 : 1   // the outline carries it then
        x: cell.width - width + 5; y: cell.height - height + 5
        glyph: "\u{F0E75}"
        MouseArea {
            id: sizer
            property bool held: false      // the drag that ends is not a click
            anchors.fill: parent
            cursorShape: Qt.SizeFDiagCursor
            preventStealing: true
            Accessible.role: Accessible.Button
            Accessible.name: "Resize " + cell.it.label
            Accessible.onPressAction: ControlCenter.nextSize(cell.id_)
            onPressed: m => { held = false; cell.begin(sizer, m); cell.pick() }
            onPositionChanged: m => { if (pressed) cell.pull(sizer, m, true) }
            onReleased: { held = cell.sizing || cell.quit; if (cell.sizing) grid.drop() }
            onCanceled: grid.forget()
            onClicked: if (!held) ControlCenter.nextSize(cell.id_)
        }
    }
    Rectangle {   // while its corner is dragged: the size it will be
        visible: cell.sizing
        anchors.centerIn: parent
        width: said.implicitWidth + Theme.spaceM * 2; height: said.implicitHeight + Theme.spaceXs * 2; radius: height / 2
        color: Theme.accent
        Text { id: said; anchors.centerIn: parent; text: ControlCenter.sizeName(cell.size); color: Theme.accentText; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold } }
    }
}
