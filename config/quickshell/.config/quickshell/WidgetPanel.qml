import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Controls

// The widget panel's window: the board at the side of the screen, straight on the desktop, between the bar and the dock.
// Escape or a click beside it closes. A right-click on a tile (or "Edit widgets") arranges it; the widgets not in use then
// stand in a list beside it, and in its place the settings of the widget whose pencil you press (WidgetEditor).
// `pinned`: the one that is part of the desktop. It stays, under the windows, and `raised` only brings it to the front.
PanelWindow {
    id: win
    property bool pinned: false
    property var home: null                      // pinned: its screen
    property bool raised: false                  // in front, with the keyboard
    readonly property bool editing: raised && Widgets.editing
    onEditingChanged: root.forceActiveFocus()   // off the tile that had it: outside editing it may not take part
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
    readonly property int column: tiles.width
    readonly property int margin: Theme.spaceM

    screen: (pinned ? home : Widgets.screen) ?? Quickshell.screens[0]
    visible: pinned || raised || reveal > 0
    anchors { top: true; bottom: true; right: atRight; left: !atRight }
    implicitWidth: column + margin * 3 + editor.width + (atRight ? Theme.reserveRight : Theme.reserveLeft)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "qs-widgets"
    WlrLayershell.layer: raised || !pinned ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: raised ? WlrKeyboardFocus.Exclusive : pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { item: win.raised ? strip : win.pinned ? tiles : null; Region { item: win.editing ? tiles.picked !== "" ? editor : gallery : null } }
    // armed a beat after opening: Hyprland clears a grab that starts in the same commit as the panel's new mask
    HyprlandFocusGrab { id: grab; property bool armed: false; active: armed && !Osk.visible; windows: [win]; onCleared: Widgets.close() }
    Timer { id: arm; interval: Theme.menuArm; onTriggered: grab.armed = win.raised }

    property real reveal: 0
    Binding on reveal { value: win.raised || win.pinned ? 1 : 0 }
    Behavior on reveal { NumberAnimation { duration: win.reveal < 0.5 ? Theme.enter * 1.7 : Theme.exit; easing.type: Easing.Linear } }
    onRaisedChanged: if (raised) { arm.restart(); if (!pinned) flick.contentY = 0; root.forceActiveFocus() } else { arm.stop(); grab.armed = false; tiles.forget() }

    FocusScope {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: if (tiles.picked !== "") tiles.picked = ""; else if (Widgets.editing) Widgets.editing = false; else if (win.raised) Widgets.close(); else root.forceActiveFocus()

        Item {
            id: strip
            anchors { top: parent.top; bottom: parent.bottom; topMargin: Theme.reserveTop; bottomMargin: Theme.reserveBottom }
            x: win.atRight ? parent.width - width - Theme.reserveRight : Theme.reserveLeft
            width: win.column + win.margin * 2
            MouseArea { anchors.fill: parent; enabled: win.raised; onClicked: if (tiles.picked !== "") tiles.picked = ""; else if (Widgets.editing) Widgets.editing = false; else Widgets.close(); Accessible.ignored: true }

            Flickable {
                id: flick
                anchors.fill: parent
                contentHeight: Math.max(height, tiles.height + win.margin * 2 + (foot.visible ? foot.height + win.margin : 0) + (done.visible ? done.height + win.margin : 0))
                boundsBehavior: Flickable.StopAtBounds
                interactive: tiles.draft === null
                ScrollBar.vertical: GlassScrollBar {}
                clip: true
                NumberAnimation { id: toEnd; target: flick; property: "contentY"; to: Math.max(0, flick.contentHeight - flick.height); duration: Theme.anim; easing.type: Theme.easing }
                WidgetBoard {
                    id: tiles
                    x: win.margin; y: win.margin
                    editing: win.editing
                    live: win.live
                    atRight: win.atRight
                    reveal: win.reveal
                    onEdit: Widgets.show(win.screen?.name, true)
                }
                Ground {   // at the end of the side panel; on the desktop nothing but the widgets shows, a right-click edits them
                    id: foot
                    visible: win.raised && !win.editing && !win.pinned
                    anchors { horizontalCenter: parent.horizontalCenter }
                    y: tiles.y + tiles.height + (Widgets.saved.length ? win.margin : 0)
                    opacity: tiles.arrived(8)
                    PillButton { text: "Edit widgets"; onClicked: Widgets.editing = true }
                }
            }
            Ground {   // always in reach, however far the tiles are scrolled
                id: done
                visible: win.editing
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: win.margin }
                PillButton { text: "Done"; primary: true; onClicked: Widgets.editing = false }
            }
        }
        component Ground: Rectangle {   // a button on the desktop itself brings its own ground
            default property alias button: slot.data
            width: slot.childrenRect.width; height: slot.childrenRect.height; radius: height / 2
            color: Theme.glassStrong
            Item { id: slot; anchors.fill: parent }
        }

        WidgetGallery {
            id: gallery
            width: Math.round(250 * Math.max(1, Theme.fontScale))
            x: win.atRight ? strip.x - width : strip.x + strip.width
            y: strip.y + win.margin
            height: Math.min(implicitHeight, strip.height - win.margin * 2)
            shown: win.editing && tiles.picked === ""
            onAdded: toEnd.restart()
            fromRight: win.atRight
        }
        WidgetEditor {
            id: editor
            width: Math.round(460 * Math.max(1, Theme.fontScale))
            x: win.atRight ? strip.x - width : strip.x + strip.width
            y: gallery.y
            height: Math.min(implicitHeight, strip.height - win.margin * 2)
            board: tiles
            onLeave: to => { Widgets.close(); SettingsApp.show(to) }
        }
    }
}
