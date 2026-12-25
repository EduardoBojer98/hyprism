pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// The Dynamic Island's one state machine. Island.qml draws one surface per screen; whatever opens, switches or
// closes the island goes through here, so there is never more than one expanded view, on one screen.
//   view    "" (collapsed) | one of `views`
//   screen  the screen it is expanded on (the others stay collapsed)
// `qs ipc call island open media|calendar|notifications`, `close`, `toggle <view>`, `state`.
// side: where the open view grows: the central island, or the left / right pill that holds the item opening it.
Singleton {
    id: root
    // the player shows only while something plays (owner, D18), held a moment past a pause or a track change so
    // the island doesn't flicker
    readonly property bool playing: Sys.player?.isPlaying ?? false
    onPlayingChanged: if (!playing) hold.restart()
    Timer { id: hold; interval: Theme.islandMediaHold }
    readonly property bool media: playing || hold.running
    readonly property var views: media ? ["media", "calendar", "notifications"] : ["calendar", "notifications"]   // grows with each widget (phase 6)
    // panels that grow out of the pill holding their bar item (or the central island when it is not on the bar)
    readonly property var hosted: ["weather", "controlcenter", "system", "keyboard", "claude"]
    readonly property var owners: ({ weather: ["weather"], controlcenter: ["status"], system: ["sysinfo", "cpu", "memory", "gpu"], keyboard: ["keyboard"], claude: ["claude"] })
    property string view: ""
    property string side: ""        // "center" | "left" | "right" while a view is open
    onViewChanged: {
        NotificationCenter.inIsland = view === "notifications"
        if (view) Popups.claim(claimer); else Popups.release(claimer)
    }
    property string screen: ""
    readonly property bool expanded: view !== ""
    readonly property QtObject claimer: QtObject { function dismiss() { root.close() } }
    // another menu or dropdown opened: this view closes
    Connections { target: Popups; function onClaimed(o) { if (o !== root.claimer && root.expanded) root.close() } }

    function focusedScreen() { return Hyprland.focusedMonitor?.name ?? "" }
    // the pill a bar item sits in: Island.qml marks its pills with `islandSide` and `islandScreen`
    function pillOf(item) {
        for (let p = item; p; p = p.parent) if (p.islandSide) return p
        return null
    }
    function sideFor(v, screenName) {
        if (!hosted.includes(v)) return "center"
        const l = Theme.barLayoutFor(screenName)
        for (const [list, side] of [["start", "left"], ["center", "center"], ["end", "right"]])
            if ((l[list] ?? []).some(i => owners[v].includes(BarItems.base(i)) && BarItems.settings(i).enabled !== false)) return side
        return "center"
    }
    // from: the item that was clicked, or a screen name, or nothing (IPC, shortcut: the item that owns the view)
    function open(v, from) {
        if (!views.includes(v) && !hosted.includes(v)) return
        const pill = typeof from === "string" ? null : pillOf(from)
        const s = pill?.islandScreen || (typeof from === "string" && from) || focusedScreen()
        screen = s
        side = !hosted.includes(v) ? "center" : pill ? pill.islandSide : sideFor(v, s)
        view = v
    }
    function toggle(v, from) {
        const pill = typeof from === "string" ? null : pillOf(from)
        const s = pill?.islandScreen || (typeof from === "string" && from) || ""
        if (view === v && (!s || s === screen)) close()
        else open(v, from)
    }
    function close() { view = ""; side = "" }
    // the next or previous view (Left / Right while expanded); the panels have no neighbours
    function step(n) {
        if (!expanded || !views.includes(view)) return
        view = views[(views.indexOf(view) + n + views.length) % views.length]
    }

    IpcHandler {
        target: "island"
        function open(v: string): void { root.open(v) }
        function toggle(v: string): void { root.toggle(v) }
        function close(): void { root.close() }
        function state(): string { return root.expanded ? root.view + " on " + root.screen : "collapsed" }
    }
}
