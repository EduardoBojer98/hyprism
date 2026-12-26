import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Controls
import "WidgetGrid.js" as Grid

// The widget panel's window: a column of tiles at the side of the screen, straight on the desktop, between the bar and
// the dock. They slide in one after another; Escape or a click beside them closes. Editing: drag a tile to move it, its
// corner buttons remove and resize it, and the widgets not in use stand in a list beside the column.
// `pinned`: the one that is part of the desktop. It stays, under the windows, and `raised` only brings it to the front.
// Keys while editing: arrows move the focused tile, Enter changes its size, Delete removes it.
PanelWindow {
    id: win
    property bool pinned: false
    property bool raised: false                  // in front, with the keyboard
    readonly property bool editing: raised && Widgets.editing
    // something of it can be seen: what its widgets read runs only then. On the desktop a tiled window covers it
    readonly property var workspace: Hyprland.monitors.values.find(m => m.name === screen?.name)?.activeWorkspace ?? null
    readonly property bool covered: (workspace?.hasFullscreen ?? false)
        || (workspace?.toplevels.values.some(t => !(t.lastIpcObject?.floating ?? false)) ?? false)
    readonly property bool live: raised || pinned && !covered
    Connections {   // Quickshell keeps what a window was when last asked: ask again when one opens, or floats or not
        target: win.pinned ? Hyprland : null
        function onRawEvent(e) { if (e.name === "openwindow" || e.name === "changefloatingmode") Hyprland.refreshToplevels() }
    }
    readonly property bool atRight: Config.widgets.side !== "left"
    readonly property int unit: Math.round(Config.widgets.cell * Math.max(1, Theme.fontScale))   // one cell
    readonly property int gap: Theme.spaceM
    readonly property int column: unit * 2 + gap
    readonly property int margin: Theme.spaceM
    // the order while a tile is dragged; saved when it is let go
    property var draft: null
    readonly property var list: draft ?? Widgets.saved
    readonly property var grid: Grid.pack(list)
    property string dragged: ""

    screen: (pinned ? Widgets.home : Widgets.screen) ?? Quickshell.screens[0]
    visible: pinned || raised || reveal > 0
    anchors { top: true; bottom: true; right: atRight; left: !atRight }
    implicitWidth: column + margin * 3 + gallery.width + (atRight ? Theme.reserveRight : Theme.reserveLeft)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "qs-widgets"
    WlrLayershell.layer: raised || !pinned ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: raised ? WlrKeyboardFocus.Exclusive : pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { item: win.raised ? strip : win.pinned ? tiles : null; Region { item: win.editing ? gallery : null } }
    // armed a beat after opening: Hyprland clears a grab that starts in the same commit as the panel's new mask
    HyprlandFocusGrab { id: grab; property bool armed: false; active: armed && !Osk.visible; windows: [win]; onCleared: Widgets.close() }
    Timer { id: arm; interval: Theme.menuArm; onTriggered: grab.armed = win.raised }

    property real reveal: 0
    Binding on reveal { value: win.raised || win.pinned ? 1 : 0 }
    Behavior on reveal { NumberAnimation { duration: win.reveal < 0.5 ? Theme.enter * 1.7 : Theme.exit; easing.type: Easing.Linear } }
    // a tile's own way in: `order` of them later than the first, slowing down as it lands
    function arrived(order) { const late = Math.min(order, 8) * 0.05; return 1 - Math.pow(1 - Math.max(0, Math.min(1, (reveal - late) / 0.6)), 3) }

    function drop() {
        if (draft) Widgets.save(draft)
        draft = null; dragged = ""
    }
    onRaisedChanged: if (raised) { arm.restart(); if (!pinned) flick.contentY = 0; root.forceActiveFocus() } else { arm.stop(); grab.armed = false; draft = null; dragged = "" }

    FocusScope {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: if (Widgets.editing) Widgets.editing = false; else if (win.raised) Widgets.close(); else root.forceActiveFocus()

        Item {
            id: strip
            anchors { top: parent.top; bottom: parent.bottom; topMargin: Theme.reserveTop; bottomMargin: Theme.reserveBottom }
            x: win.atRight ? parent.width - width - Theme.reserveRight : Theme.reserveLeft
            width: win.column + win.margin * 2
            MouseArea { anchors.fill: parent; enabled: win.raised; onClicked: if (Widgets.editing) Widgets.editing = false; else Widgets.close(); Accessible.ignored: true }

            Flickable {
                id: flick
                anchors.fill: parent
                contentHeight: Math.max(height, tiles.height + foot.height + win.margin * 3)
                boundsBehavior: Flickable.StopAtBounds
                interactive: win.dragged === ""
                ScrollBar.vertical: GlassScrollBar {}
                clip: true
                Item {
                    id: tiles
                    x: win.margin; y: win.margin
                    width: win.column
                    height: Math.max(0, win.grid.rows * (win.unit + win.gap) - win.gap)
                    Repeater {
                        // plain ids, so a tile stays the same tile when it moves or changes size
                        model: ScriptModel { values: win.list.map(k => Grid.idOf(k)) }
                        WidgetCard { panel: win }
                    }
                }
                Row {
                    id: foot
                    anchors { horizontalCenter: parent.horizontalCenter }
                    y: tiles.y + tiles.height + (win.list.length ? win.margin : 0)
                    spacing: Theme.spaceS
                    visible: win.raised
                    opacity: win.arrived(8)
                    Repeater {
                        model: win.editing ? ["Done"] : ["Edit widgets"]
                        Rectangle {   // on the desktop itself, so it brings its own ground
                            required property string modelData
                            width: button.implicitWidth; height: button.implicitHeight; radius: button.radius
                            color: Theme.glassStrong
                            PillButton { id: button; text: parent.modelData; primary: win.editing; onClicked: Widgets.editing = !Widgets.editing }
                        }
                    }
                }
            }

        }

        WidgetGallery {
            id: gallery
            width: Math.round(250 * Math.max(1, Theme.fontScale))
            x: win.atRight ? strip.x - width : strip.x + strip.width
            y: strip.y + win.margin
            height: Math.min(implicitHeight, strip.height - win.margin * 2)
            shown: win.editing
            fromRight: win.atRight
        }
    }
}
