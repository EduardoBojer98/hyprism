pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// Power menu (utility menu > Power…, the Control Center's power button, `qs ipc call power toggle`):
// one of three designs over the focused screen (Config.powerMenu.style: horizon, tiles, column).
//   Click or arrows + Enter, or an action's key (L S H O R P) or number (1-6) · Log out, Restart and
//   Shut down ask for a second press · Esc or a click outside closes.
// Which actions, in what order: Config.powerMenu.actions.
// The designs are in PowerMenuBody, which Settings also draws as its preview.
Singleton {
    id: root

    property bool open: false
    property int selected: 0
    property string confirming: ""     // id of the action waiting for its second press
    property string host: ""
    property string uptime: ""
    readonly property bool details: Config.powerMenu.details

    // the chosen ones in their order; hibernate only where it works; none chosen: all of them
    function pickActions(ids) {
        const list = ids.map(id => allActions.find(a => a.id === id)).filter(a => a && (a.id !== "hibernate" || Machine.canHibernate))
        return list.length ? list : allActions.filter(a => a.id !== "hibernate" || Machine.canHibernate)
    }
    readonly property int confirmTime: 4000   // the second press has to come within this
    // what an action does, in a line; the ones that close everything say how much is open
    function note(a) {
        if (!a.then) return a.about
        const n = Hyprland.toplevels.values.length
        return n ? "Closes " + n + (n === 1 ? " window, " : " windows, ") + a.then : a.then.charAt(0).toUpperCase() + a.then.slice(1)
    }
    readonly property var actions: pickActions(Config.powerMenu.actions)
    readonly property var allActions: [
        { id: "lock", key: "L",      icon: "\u{F033E}", label: "Lock",      cmd: "loginctl lock-session", about: "Everything keeps running" },
        { id: "suspend", key: "S",   icon: "\u{F04B2}", label: "Sleep",     cmd: "systemctl suspend", about: "Pauses here, wakes in a moment" },
        { id: "hibernate", key: "H", icon: "\u{F0717}", label: "Hibernate", cmd: "systemctl hibernate", about: "Saves to disk and switches off" },
        { id: "logout", key: "O",    icon: "\u{F0343}", label: "Log out",   cmd: "hyprshutdown", then: "back to sign-in", confirm: true },
        { id: "reboot", key: "R",    icon: "\u{F0709}", label: "Restart",   cmd: "systemctl reboot", then: "starts again", confirm: true },
        { id: "poweroff", key: "P",  icon: "\u{F0425}", label: "Shut down", cmd: "systemctl poweroff", then: "switches off", confirm: true, danger: true },
    ]

    function show() { selected = 0; confirming = ""; info.running = true; open = true }
    function hide() { open = false; confirming = "" }
    function toggle() { if (open) hide(); else show() }
    function pick(i) { if (i !== selected) { selected = i; confirming = "" } }
    function activate(i) {
        const a = actions[i]
        pick(i)
        if (a.confirm && Config.powerMenu.confirm && confirming !== a.id) { confirming = a.id; confirmReset.restart(); return }
        hide()
        // after the fade, so the lock screen or logout doesn't capture the menu
        Quickshell.execDetached(["sh", "-c", "sleep 0.25; " + a.cmd])
    }

    IpcHandler {
        target: "power"
        function toggle(): void { root.toggle() }
    }

    Process {
        id: info
        command: ["sh", "-c", "uname -n; uptime -p | sed 's/^up //'"]
        stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); root.host = l[0] ?? ""; root.uptime = l[1] ?? "" } }
    }
    Timer { id: confirmReset; interval: root.confirmTime; onTriggered: root.confirming = "" }

    Overlay {
        name: "power"
        open: root.open
        bare: true
        onDismissed: root.hide()
        onKeyPressed: event => {
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
            const n = root.actions.length, t = event.text.toUpperCase()
            const byKey = root.actions.findIndex((a, i) => a.key === t || String(i + 1) === t)
            const enter = [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)
            if (event.key === Qt.Key_Escape) root.hide()
            else if (byKey >= 0 || enter) {
                // a key held down repeats: that must not count as the second press
                if (!event.isAutoRepeat) root.activate(enter ? root.selected : byKey)
            }
            else if (event.key === Qt.Key_Tab) root.pick((root.selected + 1) % n)
            else if (event.key === Qt.Key_Backtab) root.pick((root.selected - 1 + n) % n)
            else if (event.key === Qt.Key_Right) root.pick(content.step(1, 0))
            else if (event.key === Qt.Key_Left) root.pick(content.step(-1, 0))
            else if (event.key === Qt.Key_Down) root.pick(content.step(0, 1))
            else if (event.key === Qt.Key_Up) root.pick(content.step(0, -1))
            else return
            event.accepted = true
        }

        PowerMenuBody {
            id: content
            anchors.fill: parent
            menu: root
            shown: root.open
        }
    }
}
