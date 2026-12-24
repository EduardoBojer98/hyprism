pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// Alt+Tab: the open windows, most recently used first, as a row of cards. Hold Alt and press Tab
// (Shift+Tab goes back), let go of Alt to switch; Escape or a click outside cancels.
// Hyprland binds Alt+Tab to the hyprism:alttab-* shortcuts; while the row is open it has the keyboard,
// so letting go of Alt arrives here. The order comes from Hyprland's focus history, read once per opening.
Singleton {
    id: root

    property bool open: false
    property var windows: []    // [{ address, title, cls, ws }], most recent first
    property int index: 0
    property int pending: 0     // steps asked for before the list arrived (a quick Alt+Tab)

    function next() { step(1) }
    function prev() { step(-1) }
    function step(d) {
        if (!open) { open = true; pending = d; reader.running = true; return }
        if (windows.length === 0) { pending += d; return }
        index = (index + d + windows.length) % windows.length
    }
    function commit() {
        const w = windows[index]
        cancel()
        if (w) focusWindow(w.address)
    }
    function cancel() { open = false; windows = []; index = 0; pending = 0; keyed = false }

    // go to a window. A sheet that is just closing hands the keyboard back to the window under it, sometimes after
    // this: look again a moment later, and go there once more if it did.
    function focusWindow(address) { again.address = address; again.go(); again.restart() }
    Timer {
        id: again
        property string address
        function go() { Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ window = "address:${address}" })`]) }
        interval: 180
        onTriggered: if ("0x" + Hyprland.activeToplevel?.address !== address) go()
    }

    // A quick Alt+Tab lets go of Alt before the row has the keyboard, so that never arrives here:
    // ask Hyprland whether the key is still down, once as the row opens and once when it surely has the keyboard.
    property bool keyed: false   // opened by the shortcut, not by a command
    function press(d) { if (!open) keyed = true; step(d) }
    Timer { id: settled; interval: 200; onTriggered: root.askHeld() }
    function askHeld() { if (open && keyed) held.running = true }
    Process {
        id: held
        command: ["hyprctl", "repl", 'for _, k in ipairs({ "Alt_L", "Alt_R", "Super_L", "Super_R", "Control_L", "Control_R" }) do if hl.is_key_down(k) then return "held" end end return "up"']
        stdout: StdioCollector { onStreamFinished: if (root.open && root.keyed && text.trim() === "up") root.commit() }
    }

    Process {
        id: reader
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = []
                try { list = JSON.parse(text) } catch (e) { list = [] }
                // mapped windows on real workspaces (not the drop-down terminal's special one), most recent first
                root.windows = list.filter(c => c.mapped && c.workspace?.id > 0)
                    .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
                    .map(c => ({ address: c.address, title: c.title, cls: c.class, ws: c.workspace.name }))
                if (root.windows.length === 0) { root.cancel(); return }
                // one press starts on the window before this one: Alt+Tab once = back to the last window
                root.index = ((root.pending > 0 ? root.pending : root.windows.length + root.pending) % root.windows.length + root.windows.length) % root.windows.length
                root.pending = 0
                root.askHeld(); settled.restart()
            }
        }
    }

    GlobalShortcut { appid: "hyprism"; name: "alttab-next"; description: "Switch windows"; onPressed: root.press(1) }
    GlobalShortcut { appid: "hyprism"; name: "alttab-prev"; description: "Switch windows backwards"; onPressed: root.press(-1) }
    IpcHandler {
        target: "alttab"
        function next(): void { root.next() }
        function prev(): void { root.prev() }
        function cancel(): void { root.cancel() }
    }

    Overlay {
        name: "alttab"
        open: root.open && root.windows.length > 0
        dim: false
        cardWidth: row.implicitWidth + Theme.spaceL * 2
        cardHeight: row.implicitHeight + Theme.spaceL * 2
        onDismissed: root.cancel()
        onKeyPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.commit(); event.accepted = true }
            else if (event.key === Qt.Key_Right) { root.step(1); event.accepted = true }
            else if (event.key === Qt.Key_Left) { root.step(-1); event.accepted = true }
        }
        onKeyReleased: event => { if ([Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Control].includes(event.key)) root.commit() }

        Flickable {
            anchors.fill: parent
            anchors.margins: Theme.spaceL
            contentWidth: row.implicitWidth
            clip: true
            // keep the chosen card in view on a narrow screen
            contentX: Math.max(0, Math.min(contentWidth - width, (row.children[root.index]?.x ?? 0) - width / 2 + 60))
            Row {
                id: row
                spacing: Theme.spaceS
                Repeater {
                    model: root.windows
                    Rectangle {
                        id: cardItem
                        required property var modelData
                        required property int index
                        readonly property bool chosen: index === root.index
                        width: 120; height: 120
                        radius: Theme.radius
                        color: chosen ? Theme.selected : "transparent"
                        border.width: chosen ? 2 : 0
                        border.color: Theme.accent
                        Accessible.role: Accessible.ListItem
                        Accessible.name: modelData.title
                        Accessible.selected: chosen
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.spaceS
                            spacing: Theme.spaceXs
                            IconImage {
                                Layout.alignment: Qt.AlignHCenter
                                implicitSize: 48
                                source: Quickshell.iconPath(DesktopEntries.heuristicLookup(cardItem.modelData.cls)?.icon ?? "", "application-x-executable")
                            }
                            Text {
                                Layout.fillWidth: true
                                text: cardItem.modelData.title || cardItem.modelData.cls
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap
                                color: cardItem.chosen ? Theme.onSelected : Theme.text
                                font { family: Theme.font; pixelSize: Theme.fontCaption }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { root.index = cardItem.index; root.commit() }
                        }
                    }
                }
            }
        }
    }
}
