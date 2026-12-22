pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick

// Picking an area or a window for the capture scripts: the screens freeze (menus and tooltips stay in the picture),
// then drag an area, click a window, or click the empty desktop (or Enter) for the whole screen. Esc or a right click cancels.
// It lives in the running shell, so it is up a frame or two after the key and draws on the graphics card.
//   open(["screenshot", "area", "--copy"])  runs the script again with what was picked: --at "x,y WxH" (layout
//   coordinates) and --from FILE, the picture. A command with "window" takes a click on a window only;
//   "record" gets no picture (it films the live screen).
//   qs ipc call picker open "screenshot area --copy"     what the scripts call; they fall back to slurp without the shell
Singleton {
    id: root

    readonly property var tools: ["screenshot", "record", "screentext"]   // the only commands IPC may start
    property string stage: ""            // "" closed | pick (each screen joins when its copy is in) | shoot (only the frozen picture shows)
    property var command: []
    readonly property bool windowsOnly: command.includes("window")
    property bool late: false            // a copy that never comes must not leave a screen without a picker
    property bool warming: false         // once, soon after the shell starts, the windows are mapped unseen: the first key is as quick as the next
    property var boxes: []               // the windows showing now, newest focus first: { x, y, w, h }, layout coordinates

    property real px: 0                  // the pointer and where the drag began, layout coordinates
    property real py: 0
    property real sx: 0
    property real sy: 0
    property bool held: false
    property var pointed: null           // the screen under the pointer
    readonly property bool dragging: held && !windowsOnly && Math.max(Math.abs(px - sx), Math.abs(py - sy)) > 4
    readonly property var target: {
        if (stage !== "pick") return null
        if (dragging) return { x: Math.min(px, sx), y: Math.min(py, sy), w: Math.max(1, Math.abs(px - sx)), h: Math.max(1, Math.abs(py - sy)) }
        return boxes.find(b => px >= b.x && px < b.x + b.w && py >= b.y && py < b.y + b.h) ?? null
    }

    function open(cmd) {
        if (stage !== "") { close(); return }
        command = cmd
        boxes = []; held = false; pointed = null; px = -1e6; py = -1e6
        late = false; warming = false
        stage = "pick"
        reader.running = true
        guard.restart()
    }
    function close() { stage = ""; guard.stop() }
    // a capture key: at once, or through the script's countdown when a delay is set (Settings > Screenshots)
    function shoot(args) {
        const cmd = ["screenshot"].concat(args)
        if (Config.capture.delay > 0) Quickshell.execDetached(cmd); else open(cmd)
    }
    Timer { id: guard; interval: 400; onTriggered: root.late = true }
    Timer {   // as in CursorPopup: a window mapping would close an open popup, so it waits until none is
        running: true
        interval: Theme.startQuiet
        onTriggered: if (Popups.current || IslandState.view !== "" || root.stage !== "") restart(); else { root.warming = true; warmEnd.start() }
    }
    Timer { id: warmEnd; interval: Theme.warmFor; onTriggered: root.warming = false }

    property string geometry: ""
    property string file: ""
    function take(b) {
        if (!b || stage !== "pick") return
        const x = Math.floor(b.x), y = Math.floor(b.y)
        geometry = x + "," + y + " " + Math.max(1, Math.round(b.x + b.w - x)) + "x" + Math.max(1, Math.round(b.y + b.h - y))
        if (command[0] === "record") { close(); Quickshell.execDetached(command.concat(["--at", geometry])); return }
        file = Quickshell.env("XDG_RUNTIME_DIR") + "/hyprism-shot-" + Date.now() + ".png"
        stage = "shoot"
        settle.restart()
    }
    function takeScreen() {
        const s = pointed ?? Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
        if (s && !windowsOnly) take({ x: s.x, y: s.y, w: s.width, h: s.height })
    }
    Timer { id: settle; interval: 50; onTriggered: grim.running = true }   // the frames without the veil and the outline reach the screen
    Process {
        id: grim
        command: ["grim", "-l", "1", "-g", root.geometry, root.file]
        onExited: code => {
            root.close()
            if (code === 0) Quickshell.execDetached(root.command.concat(["--at", root.geometry, "--from", root.file]))
            else Quickshell.execDetached(["notify-send", "-a", "Screenshot", "-u", "critical", "Screenshot failed", "grim couldn't capture that selection"])
        }
    }
    Process {
        id: reader
        command: ["bash", "-c", '. "${HYPRISM_LIB:-$HOME/.local/lib/hyprism}/capture.sh"; window_boxes']
        stdout: StdioCollector {
            onStreamFinished: root.boxes = text.trim().split("\n").map(l => l.match(/^(-?\d+),(-?\d+) (\d+)x(\d+)$/)).filter(m => m)
                .map(m => ({ x: Number(m[1]), y: Number(m[2]), w: Number(m[3]), h: Number(m[4]) }))
        }
    }

    GlobalShortcut { appid: "hyprism"; name: "shot"; description: "Screenshot: drag an area or click a window"; onPressed: root.shoot(["area"]) }
    GlobalShortcut { appid: "hyprism"; name: "shot-copy"; description: "Screenshot an area, copy only"; onPressed: root.shoot(["area", "--copy"]) }
    GlobalShortcut { appid: "hyprism"; name: "shot-window"; description: "Screenshot a window"; onPressed: root.shoot(["window"]) }
    GlobalShortcut { appid: "hyprism"; name: "shot-pin"; description: "Pin an area of the screen on top"; onPressed: root.open(["screenshot", "pin"]) }
    GlobalShortcut { appid: "hyprism"; name: "shot-text"; description: "Copy text from the screen"; onPressed: root.open(["screentext"]) }
    IpcHandler {
        target: "picker"
        function open(command: string): string {
            const cmd = command.split(" ").filter(w => w)
            if (!root.tools.includes(cmd[0])) return "refused: not a capture command"
            root.open(cmd)
            return "ok"
        }
        function close(): void { root.close() }
        function stage(): string { return root.stage }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property ShellScreen modelData
            readonly property bool here: root.pointed === modelData
            readonly property real scaling: Hyprland.monitorFor(modelData)?.scale ?? 1
            // the target in this screen's own coordinates; empty = nothing under the pointer
            readonly property rect hole: root.target ? Qt.rect(root.target.x - modelData.x, root.target.y - modelData.y, root.target.w, root.target.h) : Qt.rect(0, 0, 0, 0)
            screen: modelData
            visible: root.stage !== "" || root.warming
            mask: Region { item: root.stage !== "" ? view : null }   // warming takes no input
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "hyprism-picker"   // not qs-*: those get the frosted blur, wasted behind a full-screen picture
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.stage !== "" && Hyprland.focusedMonitor?.name === modelData.name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            ScreencopyView {
                id: view   // see-through until the copy is in, so the copy never holds the picker itself
                anchors.fill: parent
                captureSource: root.stage !== "" ? win.modelData : null   // dropped on close: each opening copies anew
                live: false
            }

            Item {
                id: chrome
                anchors.fill: parent
                visible: root.stage === "pick" && (view.hasContent || root.late)
                focus: true
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) root.close()
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.takeScreen()
                    else return
                    event.accepted = true
                }

                // the veil: four sides around the target
                component Veil: Rectangle { color: Qt.rgba(0, 0, 0, 0.4) }
                readonly property real topEdge: Math.max(0, Math.min(height, win.hole.y))
                readonly property real bottomEdge: Math.max(0, Math.min(height, win.hole.y + win.hole.height))
                readonly property real leftEdge: Math.max(0, Math.min(width, win.hole.x))
                readonly property real rightEdge: Math.max(0, Math.min(width, win.hole.x + win.hole.width))
                Veil { width: parent.width; height: chrome.topEdge }
                Veil { y: chrome.bottomEdge; width: parent.width; height: parent.height - y }
                Veil { y: chrome.topEdge; width: chrome.leftEdge; height: chrome.bottomEdge - y }
                Veil { x: chrome.rightEdge; y: chrome.topEdge; width: parent.width - x; height: chrome.bottomEdge - y }

                Rectangle {   // the outline, just outside what is captured
                    visible: root.target !== null
                    x: win.hole.x - 2; y: win.hole.y - 2
                    width: win.hole.width + 4; height: win.hole.height + 4
                    color: "transparent"
                    border { color: Theme.accent; width: 2 }
                }

                component Tag: Rectangle {
                    property alias text: words.text
                    width: words.implicitWidth + Theme.spaceM * 2
                    height: words.implicitHeight + Theme.spaceS
                    radius: Theme.radius === 0 ? 0 : height / 2
                    color: Theme.surfaceColor
                    border { color: Theme.stroke; width: 1 }
                    Text { id: words; anchors.centerIn: parent; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
                }
                Tag {   // the size in real pixels, under the target or inside it when there is no room
                    visible: root.target !== null && win.here
                    text: Math.round(win.hole.width * win.scaling) + " × " + Math.round(win.hole.height * win.scaling)
                    x: Math.max(8, Math.min(parent.width - width - 8, (chrome.leftEdge + chrome.rightEdge - width) / 2))
                    y: chrome.bottomEdge + 10 + height <= parent.height ? chrome.bottomEdge + 10 : chrome.bottomEdge - height - 10
                }
                Tag {   // out of the way as soon as a drag starts
                    visible: win.here && !root.held
                    text: root.windowsOnly ? "Click a window  ·  Esc cancels" : "Drag an area or click a window  ·  Enter: whole screen  ·  Esc cancels"
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 56 }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.CrossCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    Accessible.role: Accessible.Button
                    Accessible.name: "Pick a part of the screen"
                    Accessible.onPressAction: root.takeScreen()
                    // while a button is held the events keep coming to this screen, also from beyond its edge: the area
                    // can cross onto the next screen
                    function moved(mouse) {
                        root.px = win.modelData.x + mouse.x; root.py = win.modelData.y + mouse.y
                        root.pointed = win.modelData
                    }
                    onPositionChanged: mouse => moved(mouse)
                    onEntered: { root.px = win.modelData.x + mouseX; root.py = win.modelData.y + mouseY; root.pointed = win.modelData }
                    onPressed: mouse => {
                        moved(mouse)
                        if (mouse.button === Qt.RightButton) { root.close(); return }
                        root.sx = root.px; root.sy = root.py; root.held = true
                    }
                    onReleased: mouse => {
                        if (!root.held) return
                        moved(mouse)
                        const t = root.target
                        root.held = false
                        if (t) root.take(t); else root.takeScreen()
                    }
                    onCanceled: root.held = false
                }
            }
        }
    }
}
