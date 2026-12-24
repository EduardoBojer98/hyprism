pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import "ClipKind.js" as ClipKind

// Clipboard history (Super+V), opened at the cursor: pins, then day by day, filtered by what you type and by kind.
// ~/.local/bin/clipstore keeps it on disk (wl-paste --watch, one call per copy, no polling), so it outlives a restart. Choosing an entry puts
// it back on the clipboard with its original MIME type and presses Ctrl+V in the app you were
// in (Ctrl+Shift+V in terminals); without wtype it just stays on the clipboard.
// Keys: type to search · ↑↓ move · ←→ kind (while nothing is typed) · Enter paste · Space preview · Ctrl+P pin · Delete remove · Esc
Singleton {
    id: root

    property var entries: []           // from `clipstore list`, each with its `type` (ClipKind.js)
    property string filter: ""
    property string only: ""           // show one type; "" = all
    property date now: new Date()      // when the list was opened: what "Today" is
    property bool terminalFocused: false
    property string expandedId: ""

    readonly property var shown: {
        const q = filter.trim().toLowerCase()
        const list = entries.filter(e => (!only || e.type === only) && (!q || e.preview.toLowerCase().includes(q)))
        let last = ""
        return list.filter(e => e.pinned).concat(list.filter(e => !e.pinned)).map(e => {   // pins first; the first of each day carries its name
            const heading = e.pinned ? "Pinned" : dayText(e.time)
            if (heading === last) return e
            last = heading
            return Object.assign({ heading: heading }, e)
        })
    }
    readonly property var typeNames: ({ text: "Text", link: "Links", image: "Images", files: "Files", colour: "Colours" })
    readonly property var types: Object.keys(typeNames).filter(t => entries.some(e => e.type === t))   // the kinds there are
    readonly property real since: entries.reduce((t, e) => Math.min(t, e.time), now.getTime())       // the oldest one's time
    function stepType(d) { const all = [""].concat(types); only = all[Math.max(0, Math.min(all.length - 1, all.indexOf(only) + d))] }
    function dayText(t) {
        const d = ClipKind.daysAgo(t, now.getTime())
        return d <= 0 ? "Today" : d === 1 ? "Yesterday" : Qt.formatDate(new Date(t), d < 7 ? "dddd" : "d MMMM")
    }
    function timeText(e) { return e.pinned && ClipKind.daysAgo(e.time, now.getTime()) > 0 ? Qt.formatDate(new Date(e.time), "d MMM") : Qt.formatTime(new Date(e.time), Config.bar.clock24 ? "HH:mm" : "h:mm AP") }
    function sizeText(bytes) { return bytes < 1024 ? bytes + " B" : bytes < 1048576 ? Math.round(bytes / 1024) + " KB" : (bytes / 1048576).toFixed(1) + " MB" }

    function toggle() { popup.toggle() }
    function reload() { lister.running = true }

    signal pasted()
    // Fresh list and the focused window's type (terminals paste with Ctrl+Shift+V)
    function prepare() { now = new Date(); only = ""; filter = ""; expandedId = ""; reload(); focused.running = true }
    function paste(e) {
        popup.hide()
        pasted()
        Quickshell.execDetached(Config.clipboard.autoPaste
            ? ["clipstore", "paste", e.id, root.terminalFocused ? "1" : "0"]
            : ["clipstore", "copy", e.id])
    }
    // Copy any text and paste it where the user was (launcher snippets)
    function pasteText(text) { Quickshell.execDetached(["clipstore", "text", text, root.terminalFocused ? "1" : "0"]) }
    function run(args) { Quickshell.execDetached(["clipstore"].concat(args)); refresh.restart() }

    GlobalShortcut { appid: "hyprism"; name: "clipboard"; description: "Clipboard history"; onPressed: root.toggle() }
    IpcHandler {
        target: "clipboard"
        function toggle(): void { root.toggle() }
    }

    Process {
        id: lister
        property string last: ""
        command: ["clipstore", "list"]
        stdout: StdioCollector { onStreamFinished: { if (text === lister.last) return; lister.last = text; 
            try { root.entries = JSON.parse(text).map(e => Object.assign(e, { type: ClipKind.of(e.kind, e.preview) })) }
            catch (e) { root.entries = [] } } }   // an unchanged list leaves the open one alone
    }
    Process {
        id: focused
        command: ["hyprctl", "-j", "activewindow"]
        stdout: StdioCollector {
            onStreamFinished: {
                let c = ""
                try { c = JSON.parse(text).class ?? "" } catch (e) {}
                root.terminalFocused = /ghostty|kitty|alacritty|foot|konsole|wezterm|terminal/i.test(c)
            }
        }
    }
    Timer { id: refresh; interval: 150; onTriggered: root.reload() }

    CursorPopup {
        id: popup
        name: "clipboard"
        prewarm: true
        boxWidth: 440
        // as tall as the history needs (a small box when it is empty), up to 600
        boxHeight: Math.min(600, popup.maxHeight, Theme.spaceM * 2 + header.height + Theme.spaceS * 3 + Theme.controlHeight + Math.max(clipView.list.contentHeight, 64))
        focusItem: search
        onOpened: { search.text = ""; root.prepare(); clipView.reset() }

        Glass {
            anchors.fill: parent
            strong: true
            radius: Theme.radiusLarge

            Column {
                id: header
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceM }
                spacing: Theme.spaceS

                PanelPart {
                    width: parent.width
                    shown: popup.open; order: 0
                    PanelHead {
                        width: parent.width
                        glyph: "\u{F0147}"; title: "Clipboard"
                        sub: root.entries.length + (root.entries.length === 1 ? " item" : " items") + (ClipKind.daysAgo(root.since, root.now.getTime()) > 0 ? " since " + Qt.formatDate(new Date(root.since), "d MMMM") : "")
                        Row {
                            spacing: Theme.spaceXs
                            Chip {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: Config.clipboard.paused ? "\u{F040A}" : "\u{F03E4}"
                                label: Config.clipboard.paused ? "Paused" : ""
                                accessibleName: Config.clipboard.paused ? "Resume history" : "Pause history"
                                active: Config.clipboard.paused
                                onClicked: Config.set("clipboard", "paused", !Config.clipboard.paused)
                            }
                            ConfirmButton { visible: root.entries.some(e => !e.pinned); ask: "Clear for good?"; onConfirmed: root.run(["clear"]) }
                        }
                    }
                }

                PanelPart {
                    width: parent.width
                    shown: popup.open; order: 1
                    Rectangle {
                        width: parent.width; height: 34
                        radius: height / 2
                        color: Theme.fill
                        border { color: search.activeFocus ? Theme.accent : Theme.stroke; width: 1 }
                        Text {
                            id: glyph
                            anchors { left: parent.left; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                            text: "\u{F0349}"
                            color: Theme.subtext
                            font { family: Theme.iconFont; pixelSize: Theme.iconSmall }
                        }
                        TextInput {
                            id: search
                            anchors { left: glyph.right; leftMargin: Theme.spaceS; right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
                            color: Theme.text
                            selectionColor: Theme.accent
                            font { family: Theme.font; pixelSize: Theme.fontSize }
                            onTextChanged: { root.filter = text; clipView.reset() }
                            Text { visible: !search.text; text: "Search history"; color: Theme.muted; font: search.font }

                            Keys.onUpPressed: clipView.up()
                            Keys.onDownPressed: clipView.down()
                            Keys.onReturnPressed: clipView.paste()
                            Keys.onEnterPressed: clipView.paste()
                            Keys.onEscapePressed: popup.hide()
                            Keys.onLeftPressed: event => { if (search.text) event.accepted = false; else { root.stepType(-1); clipView.reset() } }
                            Keys.onRightPressed: event => { if (search.text) event.accepted = false; else { root.stepType(1); clipView.reset() } }
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Delete) { clipView.remove(); event.accepted = true }
                                else if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier)) { clipView.pin(); event.accepted = true }
                                else if (event.key === Qt.Key_Space && !search.text) { clipView.expand(); event.accepted = true }
                            }
                        }
                    }
                }

                PanelPart {
                    width: parent.width
                    shown: popup.open; order: 1
                    Row {   // one kind only; just the kinds there are
                        visible: root.types.length > 1
                        spacing: 2
                        Repeater {
                            model: [""].concat(root.types)
                            Chip {
                                required property string modelData
                                label: root.typeNames[modelData] ?? "All"
                                active: root.only === modelData
                                onClicked: { root.only = modelData; clipView.reset(); search.forceActiveFocus() }
                            }
                        }
                    }
                }
            }

            PanelPart {
                anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: foot.top; margins: Theme.spaceS }
                shown: popup.open; order: 2
                ClipboardView {
                    id: clipView
                    anchors.fill: parent
                }
            }
            PanelPart {
                id: foot
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.spaceM }
                implicitHeight: Theme.controlHeight
                shown: popup.open; order: 3
                Text {
                    anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                    visible: clipView.current !== null
                    text: "↵ Paste    Space Preview    Ctrl P Pin    Del Delete"
                    color: Theme.muted
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
                PanelFoot { anchors.right: parent.right; width: implicitWidth; page: "clipboard"; label: "Settings"; onActivated: popup.hide() }
            }
        }
    }
}
