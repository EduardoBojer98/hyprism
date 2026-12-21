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
Singleton {
    id: root
    // the player shows only while something plays (owner, D18), held a moment past a pause or a track change so
    // the island doesn't flicker
    readonly property bool playing: Sys.player?.isPlaying ?? false
    onPlayingChanged: if (!playing) hold.restart()
    Timer { id: hold; interval: Theme.islandMediaHold }
    readonly property bool media: playing || hold.running
    readonly property var views: media ? ["media", "calendar", "notifications"] : ["calendar", "notifications"]   // grows with each widget (phase 6)
    property string view: ""
    onViewChanged: NotificationCenter.inIsland = view === "notifications"
    property string screen: ""
    readonly property bool expanded: view !== ""

    function focusedScreen() { return Hyprland.focusedMonitor?.name ?? "" }
    function open(v, screenName) {
        if (!views.includes(v)) return
        screen = screenName || focusedScreen()
        view = v
    }
    function toggle(v, screenName) {
        if (view === v && (!screenName || screenName === screen)) close()
        else open(v, screenName)
    }
    function close() { view = "" }
    // the next or previous view (Left / Right while expanded)
    function step(n) {
        if (!expanded) return
        view = views[(views.indexOf(view) + n + views.length) % views.length]
    }

    IpcHandler {
        target: "island"
        function open(v: string): void { root.open(v, "") }
        function toggle(v: string): void { root.toggle(v, "") }
        function close(): void { root.close() }
        function state(): string { return root.expanded ? root.view + " on " + root.screen : "collapsed" }
    }
}
