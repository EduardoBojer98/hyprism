pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Effects

// Mission Control (Super+W, Spotlight "Mission Control", `qs ipc call overview toggle`): on the
// focused screen, every open window spread out with previews (or only the current desktop's:
// Settings > Mission Control > Windows, or the buttons at the bottom), and the desktops in a strip along the top.
//   Type to filter the windows by app or title · middle-click, ✕ or Delete closes a window
//   Click a window to go to it · drag it onto a desktop, or Ctrl+1-9, to move it there (drop on + for a new one)
//   · click a desktop (or press 1-9) to switch · arrows (the window that way) or Tab, then Enter, pick one
//   · Esc or a click on empty space closes.
// Minimised windows (special:minimized) stay in the dock and aren't shown here.
// The windows lift off their real places into rows over the softened wallpaper, and fly back on close, so the
// overview reads as the same desktop seen from further away. The parts: MissionWindow, MissionSpace.
// Kept fast: the wallpaper is blurred once, small, before it is needed; each window is pictured once, only the
// selected one plays live; the desktops' small pictures wait until the windows have landed.
Singleton {
    id: root

    property bool open: false
    property var mon: null           // { name, id, x, y, w, h, ws }
    readonly property var mc: Config.missionControl
    property var clients: []         // hyprctl clients on the normal workspaces of every screen
    property var groups: []          // { name, here, spaces: [{ id, x, y, w, h }] }: one per screen shown, left to right
    readonly property var spaces: groups.reduce((a, gr) => a.concat(gr.spaces), [])   // every workspace shown, with its screen's place and size
    property int nextSpace: 1        // lowest workspace id no screen is using
    property int viewing: 0          // the workspace whose windows are laid out (browse: the one picked above)
    property int selected: -1
    property bool everything: false  // every open window, not only the desktop being viewed
    property string query: ""        // typed while open: filters the windows by app name, class or title
    property var dragging: null      // client being dragged
    property int awaited: 0          // up but see-through: this many windows still need their picture before it starts
    property bool snapping: false
    // 0 = the desktop as it is, 1 = the overview: drives the backdrop, the windows' flight
    // from their real places and the desktop strip's drop-in, so all of it moves as one
    property real t: open ? 1 : 0
    Behavior on t { NumberAnimation { duration: root.open ? Theme.enter : Theme.exit
                                      easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    readonly property bool landed: open && t === 1
    readonly property bool flies: Theme.travel > 0   // themes with no travel (and reduced motion) only fade
    readonly property string wallpaper: Wallpapers.current ? "file://" + Wallpapers.still(Wallpapers.current) : ""

    function appName(c) { return DesktopEntries.heuristicLookup(c.class)?.name ?? c.class }
    // the windows laid out: this desktop's first, then the other desktops in order; most recently used first within one
    readonly property var current: {
        const q = query.toLowerCase()
        const pool = everything ? clients.filter(c => mc.screens !== "this" || c.monitor === mon?.id) : clients.filter(c => c.workspace.id === viewing)
        const here = c => c.workspace.id === viewing ? 0 : 1
        return pool.filter(c => !q || [c.title, c.class, appName(c)].some(x => (x ?? "").toLowerCase().includes(q)))
                   .sort((a, b) => here(a) - here(b) || (everything ? a.workspace.id - b.workspace.id : 0) || a.focusHistoryID - b.focusHistoryID)
    }
    // address -> { client, index, x, y, w, h } in the field
    readonly property var boxes: win.visible ? layout(current, field.width, field.height) : ({})

    function closeWindow(c) { dispatch(`hl.dsp.window.close({ window = "address:${c.address}" })`); reread.restart() }
    function showAll(on) { everything = on; selected = 0 }

    function toggle() { if (open || snapping) hide(); else show() }
    function show() { everything = mc.windows !== "desktop"; query = ""; reader.running = true }
    function hide() { open = false; snapping = false; dragging = null }
    function start() { if (snapping) { snapping = false; open = true } }
    function pictured() { if (snapping && --awaited <= 0) start() }   // a window of this desktop has its picture
    function dispatch(lua) { Quickshell.execDetached(["hyprctl", "dispatch", lua]) }
    function toplevel(address) { return Hyprland.toplevels.values.find(t => "0x" + t.address === address)?.wayland ?? null }
    function focusWindow(c) { hide(); dispatch(`hl.dsp.focus({ window = "address:${c.address}" })`) }
    // after the overlay lets go of the keyboard: Hyprland then refocuses the last window, which would
    // pull an empty desktop's switch straight back to that window's desktop
    function goTo(id) { hide(); switchTo.space = id; switchTo.restart() }
    // a workspace clicked above: go there, or (Settings > Mission Control > Click) show its windows first
    function pick(id) {
        if (mc.click !== "browse" || id === viewing) { goTo(id); return }
        viewing = id
        everything = false
        selected = 0
    }
    function moveTo(c, id) {
        if (!c || c.workspace.id === id) return
        dispatch(`hl.dsp.window.move({ workspace = ${id}, follow = false, window = "address:${c.address}" })`)
        clients = clients.map(x => x.address === c.address ? Object.assign({}, x, { workspace: { id: id, name: String(id) } }) : x)   // at once; the reread confirms it
        selected = Math.max(0, current.findIndex(x => x.address === c.address))
        reread.restart()
    }

    // Rows of windows, all as tall as each other: the number of rows that shows them largest. The order is kept,
    // a row is centred, and a window is never drawn larger than 0.9 of itself.
    readonly property int label: Theme.iconLarge + Theme.spaceXl   // under a window: half its icon, and its name
    function layout(list, W, H) {
        const n = list.length, gap = Theme.spaceXl + Theme.spaceS
        const wide = list.map(c => Math.max(0.35, c.size[0] / Math.max(1, c.size[1])))
        const total = wide.reduce((a, b) => a + b, 0)
        let best = null
        for (let r = 1; r <= n; r++) {
            const rows = Array.from({ length: r }, () => [])
            let run = 0
            wide.forEach((a, i) => { rows[Math.min(r - 1, Math.floor((run + a / 2) / (total / r)))].push(i); run += a })
            if (rows.some(row => !row.length)) continue
            const h = Math.min((H - (r - 1) * gap) / r - label, ...rows.map(row => (W - (row.length - 1) * gap) / row.reduce((a, i) => a + wide[i], 0)))
            if (!best || h > best.h) best = { h: h, rows: rows }
        }
        const out = {}
        if (!best) return out
        const sized = best.rows.map(row => row.map(i => { const h = Math.min(best.h, list[i].size[1] * 0.9); return { i: i, w: h * wide[i], h: h } }))
        const tall = sized.map(row => Math.max(...row.map(b => b.h)) + label)
        let y = (H - tall.reduce((a, b) => a + b, 0) - (tall.length - 1) * gap) / 2
        sized.forEach((row, k) => {
            let x = (W - row.reduce((a, b) => a + b.w, 0) - (row.length - 1) * gap) / 2
            for (const b of row) {
                out[list[b.i].address] = { client: list[b.i], index: b.i, x: x, y: y + (tall[k] - label - b.h) / 2, w: b.w, h: b.h }
                x += b.w + gap
            }
            y += tall[k] + gap
        })
        return out
    }
    // the window an arrow leads to: the nearest that way (sideways past the end: the next or previous one)
    function step(dx, dy) {
        const n = current.length, from = boxes[current[selected]?.address]
        if (!from) return n ? 0 : -1
        let best = -1, least = Infinity
        for (const c of current) {
            const b = boxes[c.address], vx = b.x + b.w / 2 - from.x - from.w / 2, vy = b.y + b.h / 2 - from.y - from.h / 2
            const ahead = vx * dx + vy * dy, aside = Math.abs(vx * dy) + Math.abs(vy * dx)
            if (ahead > 1 && (dy ? true : aside < from.h / 2) && ahead + aside * 2 < least) { least = ahead + aside * 2; best = b.index }
        }
        return best >= 0 ? best : dx ? (selected + dx + n) % n : selected
    }

    GlobalShortcut { appid: "hyprism"; name: "overview"; description: "Mission Control"; onPressed: root.toggle() }
    IpcHandler {
        target: "overview"
        function toggle(): void { root.toggle() }
    }

    Timer { id: switchTo; property int space; interval: 120; onTriggered: root.dispatch(`hl.dsp.focus({ workspace = ${space} })`) }
    Timer { id: reread; interval: 150; onTriggered: reader.running = true }
    // never wait for the pictures for long: the frames with their icons will do
    Timer { id: snapGuard; interval: 90; onTriggered: root.start() }

    Process {
        id: reader
        command: ["hyprctl", "-j", "--batch", "monitors ; clients ; workspaces"]
        stdout: StdioCollector { onStreamFinished: { try { root.read(text) } catch (e) { console.warn("overview:", e) } } }
    }
    function read(text) {
        const [monitors, windows, workspaces] = text.split(/\n{2,}/).filter(x => x.trim()).map(x => JSON.parse(x))   // a batch's answers, blank lines between
        const m = monitors.find(x => x.focused) ?? monitors[0]
        const geo = x => { const r = x.transform % 2 === 1
            return { x: x.x, y: x.y, w: (r ? x.height : x.width) / x.scale, h: (r ? x.width : x.height) / x.scale } }
        clients = windows.filter(c => c.workspace.id > 0 && c.mapped && !c.hidden)
        // each screen's workspaces, drawn at its shape, screens left to right (or just this one)
        const all = mc.screens !== "this"
        const next = monitors.filter(x => x.id === m.id || all && Machine.realScreen(x.name))
            .sort((a, b) => a.x - b.x || a.y - b.y).map(x => {
                const g = geo(x)
                const spaces = workspaces.filter(w => w.id > 0 && w.monitorID === x.id).map(w => Object.assign({ id: w.id }, g))
                if (x.id === m.id && !spaces.some(w => w.id === x.activeWorkspace.id)) spaces.push(Object.assign({ id: x.activeWorkspace.id }, g))
                return { name: x.name.startsWith("eDP") ? "Built-in screen" : (x.model || x.description || x.name),
                         here: x.id === m.id, spaces: spaces.sort((a, b) => a.id - b.id) }
            }).filter(gr => gr.spaces.length)
        if (JSON.stringify(next) !== JSON.stringify(groups)) groups = next   // the same: the strip keeps its pictures
        const used = new Set(workspaces.map(w => w.id))
        let n = 1; while (used.has(n)) n++
        nextSpace = n
        if (open) { selected = Math.min(selected, current.length - 1); return }   // reread after a close or a move
        mon = Object.assign({ name: m.name, id: m.id, ws: m.activeWorkspace.id }, geo(m))
        viewing = m.activeWorkspace.id
        selected = current.length > 1 ? 1 : 0   // the previous window, like Alt+Tab
        // its windows need their pictures before they lift off; none to wait for, or still closing: go
        awaited = flies ? current.filter(c => c.workspace.id === viewing).length : 0
        snapping = true
        if (!awaited || t > 0) start(); else snapGuard.restart()
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === root.mon?.name) ?? Quickshell.screens[0]
        visible: root.open || root.snapping || root.t > 0
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "qs-overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onVisibleChanged: if (visible) stage.forceActiveFocus()

        Item {
            id: stage
            anchors.fill: parent
            focus: root.open

            Keys.onPressed: event => {
                const n = root.current.length, one = root.current[root.selected]
                const digit = event.key >= Qt.Key_1 && event.key <= Qt.Key_9 ? event.key - Qt.Key_0 : 0
                // typing filters; digits go to a workspace until something has been typed
                const typed = event.text.length === 1 && event.text > " " && event.text !== "\x7f"   // Escape and Delete carry a character too
                     && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                if (event.key === Qt.Key_Escape && root.query !== "") { root.query = ""; root.selected = 0 }
                else if (event.key === Qt.Key_Backspace && root.query !== "") { root.query = root.query.slice(0, -1); root.selected = 0 }
                else if (digit && event.modifiers & Qt.ControlModifier) root.moveTo(one, digit)
                else if (typed && (root.query !== "" || !digit)) { root.query += event.text; root.selected = 0 }
                else if (event.key === Qt.Key_Escape) root.hide()
                else if (event.key === Qt.Key_Tab && n) root.selected = (root.selected + 1) % n
                else if (event.key === Qt.Key_Backtab && n) root.selected = (root.selected - 1 + n) % n
                else if (event.key === Qt.Key_Right) root.selected = root.step(1, 0)
                else if (event.key === Qt.Key_Left) root.selected = root.step(-1, 0)
                else if (event.key === Qt.Key_Down) root.selected = root.step(0, 1)
                else if (event.key === Qt.Key_Up) root.selected = root.step(0, -1)
                else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && one) root.focusWindow(one)
                else if (digit) root.goTo(digit)
                else if (event.key === Qt.Key_Delete && one) root.closeWindow(one)
                else return
                event.accepted = true
            }

            // the wallpaper, softened: blurred at 480 px wide and stretched, so it costs one small pass, once.
            // It covers the desktop early in the flight and uncovers it late, so no window is seen twice.
            Item {
                anchors.fill: parent
                opacity: Math.min(1, root.t * 2.5)
                Rectangle { anchors.fill: parent; color: Theme.base }
                Item {
                    width: 480; height: Math.ceil(480 * parent.height / Math.max(1, parent.width))
                    scale: parent.width / width
                    transformOrigin: Item.TopLeft
                    Image {
                        id: paper
                        anchors.fill: parent
                        source: root.wallpaper
                        sourceSize.width: 480
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: false
                    }
                    MultiEffect { anchors.fill: parent; source: paper; autoPaddingEnabled: false; blurEnabled: true; blurMax: 32; blur: 0.6 }
                }
                Rectangle { anchors.fill: parent; color: Theme.backdrop }
            }
            // a click on empty space closes, like every other sheet (a window or a desktop closes it too)
            MouseArea { anchors.fill: parent; Accessible.ignored: true; onClicked: root.hide() }

            // ---- workspaces: a row along the top, one group per screen (Settings > Mission Control) ----
            Row {
                id: strip
                readonly property real groupGap: Theme.spaceXl * 2
                // the size picked in Settings, smaller when that many don't fit across the screen
                readonly property real thumbH: Math.min(({ small: 80, medium: 112, large: 148 })[root.mc.size] ?? 112,
                    (win.width - 160 - Theme.spaceL * root.spaces.length - groupGap * (root.groups.length - 1)) /
                    (root.spaces.reduce((a, s) => a + s.w / s.h, 0) + (root.mc.newTile ? (root.mon?.w ?? 16) / (root.mon?.h ?? 10) : 0)))
                y: Theme.spaceXl
                anchors.horizontalCenter: parent.horizontalCenter
                transform: Translate { y: root.flies ? (root.t - 1) * (strip.height + Theme.spaceXl) : 0 }
                opacity: root.t
                spacing: groupGap

                Repeater {
                    model: root.groups
                    Column {
                        id: group
                        required property var modelData
                        spacing: Theme.spaceS
                        Text {   // the screen's name, once there is more than one
                            visible: root.groups.length > 1
                            text: group.modelData.name
                            color: group.modelData.here ? Theme.text : Theme.subtext
                            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
                        }
                        Row {
                            spacing: Theme.spaceL
                            Repeater {
                                model: group.modelData.spaces
                                MissionSpace {
                                    required property var modelData
                                    space: modelData
                                    tall: strip.thumbH
                                }
                            }
                            // the empty workspace at the end of this screen's row: a click opens it and goes there,
                            // a dropped window moves to it
                            MissionSpace {
                                visible: group.modelData.here && root.mc.newTile
                                space: ({ id: root.nextSpace, x: 0, y: 0, w: root.mon?.w ?? 16, h: root.mon?.h ?? 10 })
                                tall: strip.thumbH
                                fresh: true
                            }
                        }
                    }
                }
            }

            // ---- the windows ----
            Item {
                id: field
                anchors { fill: parent; leftMargin: 64; rightMargin: 64; topMargin: strip.y + strip.height + Theme.spaceXl; bottomMargin: finder.height + Theme.spaceXl * 2 }

                Column {   // nothing to show
                    anchors.centerIn: parent
                    visible: root.current.length === 0
                    opacity: root.t
                    spacing: Theme.spaceS
                    Text {
                        id: emptyTitle
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.query !== "" ? `Nothing matches "${root.query}"` : root.everything ? "No open windows" : "No windows on this workspace"
                        color: Theme.text
                        font { family: Theme.displayFont; pixelSize: Theme.fontDisplay; weight: Theme.displayWeight }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.query !== "" ? "Backspace to change it, Escape to clear it" : root.everything ? "Open an app from the dock or the launcher" : "Pick another workspace above, or press 1–9"
                        color: Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                }

                Repeater {
                    // by address: a window that stays keeps its picture and glides to its new place when the list changes
                    model: ScriptModel { values: win.visible ? root.current.map(c => c.address) : [] }
                    MissionWindow { origin: Qt.point((root.mon?.x ?? 0) + field.x, (root.mon?.y ?? 0) + field.y) }
                }
            }

            // ---- below the windows: what is typed to filter them, and which windows are shown ----
            Glass {
                id: finder
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.spaceXl }
                width: findRow.implicitWidth + Theme.spaceS * 2
                height: findRow.implicitHeight + Theme.spaceS * 2
                radius: Theme.radius === 0 ? 0 : height / 2
                strong: true
                opacity: root.t
                Row {
                    id: findRow
                    anchors.centerIn: parent
                    spacing: Theme.spaceXs
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: Theme.spaceS; rightPadding: Theme.spaceM
                        spacing: Theme.spaceS
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; color: root.query !== "" ? Theme.accent : Theme.subtext
                               font { family: Theme.iconFont; pixelSize: Theme.glyph } }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 260)
                            elide: Text.ElideLeft
                            text: root.query !== "" ? root.query + "  (" + root.current.length + ")" : "Type to find a window"
                            color: root.query !== "" ? Theme.text : Theme.subtext
                            font { family: Theme.font; pixelSize: Theme.fontSize; weight: root.query !== "" ? Font.DemiBold : Font.Normal }
                        }
                    }
                    Chip { anchors.verticalCenter: parent.verticalCenter; label: "All windows"; active: root.everything; onClicked: root.showAll(true) }
                    Chip { anchors.verticalCenter: parent.verticalCenter; label: "This workspace"; active: !root.everything; onClicked: root.showAll(false) }
                }
            }
        }
    }

    // a click on another screen closes it too
    HyprlandFocusGrab {
        windows: [win]
        active: root.open
        onCleared: root.hide()
    }
}
