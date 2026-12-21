import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

// Dock part: the right-click menu for one dock icon: its windows, then actions.
// Used by Dock.qml, which passes itself in as `dock`.
// Right-click menu for one dock icon: its windows, then actions, as a MenuList like every other menu. It closes on
// Escape, on a click outside it, when an action runs, or when another menu or panel opens; the keyboard is MenuList's.
Glass {
    required property var dock
    id: menu
    property var entry: null      // DesktopEntry
    property var item: null       // the dock icon it belongs to
    readonly property var windows: item?.windows ?? []   // a window tile has just its own window
    readonly property bool pinned: entry ? Config.dock.pinned.includes(entry.id) : false
    function openFor(icon, appEntry) { item = icon; entry = appEntry ?? icon.modelData; Qt.callLater(() => list.forceActiveFocus()) }
    function done() {
        const back = item
        entry = null; item = null
        if (DockFocus.active && back) back.forceActiveFocus()
    }
    function dismiss() { done() }
    readonly property var windowRows: !entry ? [] : menu.windows.slice(0, 8).map(t => ({
        label: t.title || menu.entry?.name || "", window: t, run: () => dock.focus(t)
    }))
    readonly property var actionRows: !entry ? [] : [
        { label: "New window", show: menu.entry !== null, run: () => menu.entry.execute() },
        { label: "Minimise", show: menu.windows.some(t => !dock.isMinimised(t)), run: () => menu.windows.forEach(dock.minimise) },
        { label: "Restore", show: menu.windows.some(dock.isMinimised), run: () => menu.windows.filter(dock.isMinimised).forEach(dock.restore) },
        { label: menu.pinned ? "Unpin from dock" : "Pin to dock", show: menu.entry !== null, run: () => dock.setPinned(menu.entry, !menu.pinned) },
        { label: menu.item?.mid !== undefined ? "Close window" : menu.windows.length > 1 ? `Quit (${menu.windows.length} windows)` : "Quit", show: menu.windows.length > 0, run: () => menu.windows.forEach(dock.close) }
    ].filter(a => a.show)
    function runRow(r) { r.run(); done() }
    // a click anywhere outside the dock closes it (clicks on the dock itself are its icons' own)
    // armed a beat after opening: Hyprland clears a grab that starts in the same commit as the dock's new mask
    HyprlandFocusGrab { id: grab; windows: [menu.dock]; onCleared: menu.done() }
    Timer { id: arm; interval: Theme.menuArm; onTriggered: grab.active = menu.entry !== null }
    onEntryChanged: {
        if (entry) { arm.restart(); Popups.claim(menu) } else { arm.stop(); grab.active = false; Popups.release(menu) }
        open = false
        if (entry) Qt.callLater(() => open = entry !== null)   // a tick after the rows exist, so they arrive instead of appearing
    }
    property bool open: false

    visible: entry !== null
    strong: true
    radius: Theme.radius
    width: Math.round(220 * Theme.density)
    height: frame.implicitHeight + Theme.spaceS * 2
    readonly property point at: item ? dock.beside(width, height, dock.middleOf(item), Theme.spaceS) : Qt.point(0, 0)
    x: at.x; y: at.y

    ColumnLayout {
        id: frame
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceS }
        spacing: 0
        PanelPart {
            shown: menu.open; order: 0
            Text {
                id: head
                width: parent.width; leftPadding: Theme.spaceS; bottomPadding: Theme.spaceXs
                text: menu.entry?.name ?? ""; elide: Text.ElideRight
                color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
            }
        }
        PanelPart {
            shown: menu.open; order: 1
            MenuList {
                id: list
                width: parent.width
                Keys.onEscapePressed: menu.done()
                Repeater {
                    model: menu.windowRows
                    MenuRow {
                        id: winRow
                        required property var modelData
                        label: modelData.label
                        onClicked: menu.runRow(modelData)
                        Rectangle {   // focused / minimised marker
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6; height: 6; radius: 3
                            color: winRow.lit ? Theme.accentText : Theme.text
                            opacity: winRow.modelData.window?.activated ? 1 : menu.dock.isMinimised(winRow.modelData.window) ? 0.25 : 0.55
                        }
                    }
                }
                MenuDivider { visible: menu.windowRows.length > 0 }
                Repeater {
                    model: menu.actionRows
                    MenuRow {
                        required property var modelData
                        label: modelData.label
                        onClicked: menu.runRow(modelData)
                    }
                }
            }
        }
    }
}
