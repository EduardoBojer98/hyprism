pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import QtQuick

// Notification server (replaces mako). New notifications pop up as banners on the focused screen, in the
// theme's corner unless Settings > Notifications picks another (position), and stay in the
// history, which the notification centre shows (the bell, Super+N). Do Not Disturb (on by hand, or on a daily
// schedule) keeps everything but critical ones out of the banners. Each urgency has its own time on screen
// and sound. `qs ipc call notifications test` sends one through this server, the way an app would. A notification leaves the history when you dismiss it or
// the app withdraws it; the oldest go past Config.notifications.historyMax. It then moves to `earlier`, a plain
// record the centre lists under Earlier for Config.notifications.keepDays (0 = not kept); a click there opens the app.
// Both are saved to ~/.local/state/hyprism/notifications.json, so a shell restart keeps them. A saved
// one comes back as a plain record (text, icon, time): it can be read and dismissed, its app's buttons are gone.
Singleton {
    id: root

    property var history: []     // Notification objects, newest first
    property var popups: []      // the ones showing as banners now
    property var earlier: []     // closed ones as plain records (record()), newest first; closedAt: when it closed
    property var times: ({})     // id -> arrival time (ms)
    property real seenAt: 0      // when the notification centre was last open
    property real seenBefore: 0  // seenAt before this opening: newer ones are marked as missed in the centre
    function missed(n) { return !n.closedAt && timeOf(n) > seenBefore }
    // arrived since then and still in the history: counted from the history, so a dismissed or withdrawn one leaves the count
    readonly property int unread: NotificationCenter.open ? 0 : history.filter(n => (times[n.id] ?? 0) > seenAt).length
    property date now: new Date()
    readonly property var c: Config.notifications
    // the banners' place: Settings, or the theme's (Themes.qml notify.corner)
    readonly property string corner: c.position === "theme" ? Theme.current.notify.corner : c.position
    // Do Not Disturb: on by hand, or inside the daily schedule (unless turned off for the rest of this window)
    readonly property bool scheduled: c.dndSchedule && inWindow(now, c.dndFrom, c.dndTo) && now.getTime() >= skipUntil
    readonly property bool dnd: c.dnd || scheduled || Focus.dnd   // a Focus mode can hold notifications too (Focus.qml)
    readonly property string dndStatus: c.dnd ? "On" : Focus.dnd ? Focus.mode.name : scheduled ? "Until " + c.dndTo : "Off"
    property real skipUntil: 0     // the schedule was turned off by hand until then (ms)
    property int shares: 0         // shares running now; two at once stay "sharing" until both stop
    readonly property bool sharing: shares > 0   // a screen or window is being shared: no banners for people on the call to read

    // Hyprland sends "screencast>>1,<owner>" when a share starts and "screencast>>0,<owner>" when it stops
    // (screenshots send both at once, which just clears the banners from the shot).
    // shortcut: a shell restart during a share forgets it until the next share starts; fine unless that bites.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "screencast") return
            root.shares = Math.max(0, root.shares + (event.data.startsWith("1") ? 1 : -1))
            if (root.sharing) root.popups = root.popups.filter(n => n.urgency === NotificationUrgency.Critical)
        }
    }

    // history by app, the app with the newest notification first; not grouping: each one on its own, newest first
    readonly property var groups: {
        const out = []
        if (!Config.notifications.groupByApp) return history.map(n => ({ app: n.appName || "Other", items: [n] }))
        for (const n of history) {
            const app = n.appName || "Other"
            let g = out.find(x => x.app === app)
            if (!g) { g = { app: app, items: [] }; out.push(g) }
            g.items.push(n)
        }
        return out
    }

    function timeOf(n) { return times[n.id] ?? n.time ?? Date.now() }
    function ago(n) {
        const s = Math.max(0, (now.getTime() - timeOf(n)) / 1000)
        if (s < 60) return "now"
        if (s < 3600) return Math.floor(s / 60) + "m ago"
        if (s < 86400) return Math.floor(s / 3600) + "h ago"
        return Qt.formatDateTime(new Date(timeOf(n)), "d MMM HH:mm")
    }
    function iconOf(n) {
        const src = (n.image || n.appIcon || n.desktopEntry) ?? ""
        return src === "" ? "" : src.startsWith("/") || src.includes("://") ? src : Quickshell.iconPath(src, true)
    }

    // ---- sound: Config.notifications.sound (a freedesktop sound name, "" = none) at .volume
    readonly property var sounds: ({ "message-new-instant": "Chime", "message": "Message", "bell": "Bell",
                                     "complete": "Complete", "dialog-information": "Soft", "window-attention": "Attention" })
    property double lastSound: 0
    function playSound(name) {
        if (!name || Date.now() - lastSound < 800) return   // a burst of notifications plays once
        lastSound = Date.now()
        Quickshell.execDetached(["pw-play", "--volume", String(Config.notifications.volume / 100),
                                 "/usr/share/sounds/freedesktop/stereo/" + name + ".oga"])
    }
    function muted(n) { return Config.notifications.mutedApps.includes(n.appName || "Other") }

    // sizes for the banners and the centre's cards: Settings > Notifications > Density, then Text size (zoom) and Width
    readonly property string density: c.density
    readonly property int dense: density === "compact" ? 0 : density === "regular" ? 1 : 2
    readonly property real zoom: c.size / 100
    readonly property int cardWidth: c.width
    readonly property int pad: [Theme.spaceS, Theme.spaceM, Theme.spaceL][dense]
    readonly property int gap: [Theme.spaceXs, Theme.spaceS, Theme.spaceM][dense]          // between banners and cards
    readonly property bool peeks: c.groupByApp && c.style !== "feed"                       // folded ones show as edges under the card
    readonly property int between: c.style === "feed" ? -1 : peeks ? gap + Theme.spaceS : gap   // between banners; the feed's share an edge
    readonly property int lines: [2, 3, 4][dense]                                           // body lines in a banner (the centre: one more)
    readonly property int fontMeta: Math.round([Theme.fontCaption, Theme.fontLabel, Theme.fontLabel][dense] * zoom)    // app name, age, buttons
    readonly property int fontBody: Math.round([Theme.fontLabel, Theme.fontSize, Theme.fontSize][dense] * zoom)
    readonly property int fontHead: Math.round([Theme.fontSize, Theme.fontTitle, Theme.fontTitle][dense] * zoom)       // the title
    readonly property int iconSize: Math.round([Theme.iconMedium + 2, Theme.iconLarge, Theme.iconApp - Theme.spaceS][dense] * zoom)
    readonly property int iconSmall: Math.round(iconSize * 0.7)                            // inside the card's soft circle
    // how a banner comes and goes: Settings, or "drop" ("theme")
    readonly property string effect: c.effect !== "theme" ? c.effect : "drop"

    function hidePopup(n) { popups = popups.filter(x => x !== n) }
    // Click: the app's default action if it has one (invoke() closes it unless it is resident), and its window to
    // the front; without one, its window or else the app started, and the notification closed
    function activate(n) {
        // the centre closes first: its keyboard grab would hand the focus back to the old window as it goes
        const wait = NotificationCenter.open
        if (wait) NotificationCenter.toggle()
        if (n.closedAt) return focusApp(n, true, wait)   // Earlier: just the app
        const action = (n.actions ?? []).find(a => a.identifier === "default")
        focusApp(n, !action, wait)
        if (action) action.invoke()
        else n.dismiss()
    }
    // the sender's app: its desktop entry, else the app name looked up among the installed apps
    function entryOf(n) {
        if (!DesktopEntries.applications.values.length) return null
        return (n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null) ?? (n.appName ? DesktopEntries.heuristicLookup(n.appName) : null)
    }
    function focusApp(n, launch, wait) {
        const e = entryOf(n)
        const ids = [n.desktopEntry, n.appName, e?.id, e?.startupClass].filter(s => s).map(s => String(s).toLowerCase())
        const wins = Hyprland.toplevels.values.filter(t => t.wayland)
        const t = wins.find(t => ids.includes(t.wayland.appId.toLowerCase()))
               ?? (e ? wins.find(t => DesktopEntries.heuristicLookup(t.wayland.appId)?.id === e.id) : null)
        if (t) { raise.address = String(t.address).replace(/^0x/, ""); raise.interval = wait ? 200 : 1; raise.restart() }
        else if (launch && e) e.execute()
    }
    Timer { id: raise; property string address
            onTriggered: Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ window = "address:0x${address}" })`]) }
    function clearApp(app) { for (const n of history.filter(x => (x.appName || "Other") === app)) n.dismiss() }
    function clearAll() { for (const n of history.slice()) n.dismiss() }
    function minutes(hhmm) { const p = String(hhmm).split(":"); return Number(p[0]) * 60 + Number(p[1]) }
    // from-to on the clock, across midnight when `to` is earlier (22:00-07:00)
    function inWindow(d, from, to) {
        const t = d.getHours() * 60 + d.getMinutes(), a = minutes(from), b = minutes(to)
        return a === b ? false : a < b ? t >= a && t < b : t >= a || t < b
    }
    function windowEnd() {   // the next time the schedule ends
        const end = new Date(); end.setHours(0, minutes(c.dndTo), 0, 0)
        if (end.getTime() <= Date.now()) end.setDate(end.getDate() + 1)
        return end.getTime()
    }
    function toggleDnd() {
        now = new Date()
        if (dnd) { if (Focus.dnd) Focus.off(); if (scheduled) skipUntil = windowEnd(); if (c.dnd) Config.set("notifications", "dnd", false) }
        else { skipUntil = 0; if (!dnd) Config.set("notifications", "dnd", true) }   // inside its hours the schedule takes over again
    }
    function timeoutOf(n) {   // ms on screen; 0 = until dismissed. An app's own timeout wins, except for critical ones
        if (n?.urgency === NotificationUrgency.Critical) return c.timeoutCriticalSec * 1000
        if ((n?.expireTimeout ?? 0) > 0) return n.expireTimeout * 1000
        return (n?.urgency === NotificationUrgency.Low ? c.timeoutLowSec : c.timeoutSec) * 1000
    }
    function soundOf(n) { return n.urgency === NotificationUrgency.Critical ? c.soundCritical : n.urgency === NotificationUrgency.Low ? c.soundLow : c.sound }
    function appOf(n) { return n?.appName || "Other" }
    function groupOf(n) { return n?.urgency === NotificationUrgency.Critical ? "!" + n.id : appOf(n) }   // critical ones never fold

    // the banners on screen: the newest first, one per app when grouped (with how many more it holds)
    readonly property var shown: (c.groupByApp ? popups.filter((n, i) => popups.findIndex(x => groupOf(x) === groupOf(n)) === i) : popups).slice(0, c.maxVisible)
    function waiting(n) { return c.groupByApp ? popups.filter(x => x !== n && groupOf(x) === groupOf(n)).length : 0 }
    // a banner's time is up: grouped, its app's older banners go with it (they are in the history)
    function expire(n) {
        popups = popups.filter(x => x !== n && !(c.groupByApp && groupOf(x) === groupOf(n)))
        if (n?.transient) n.expire()
    }

    // A test notification, sent over D-Bus to this server like any app's (Settings > Notifications, IPC)
    function test(urgency) {
        const u = ({ low: 0, normal: 1, critical: 2 })[urgency] ?? 1
        const text = [
            ["Low priority test", `Low-priority notifications stay for ${c.timeoutLowSec} s` + (c.soundLow ? " and play their own sound." : " and make no sound.")],
            ["Test notification", `This is how notifications look with your settings. It stays for ${c.timeoutSec} s.`],
            ["Critical test", c.timeoutCriticalSec > 0 ? `Critical notifications stay for ${c.timeoutCriticalSec} s, even during Do Not Disturb.`
                                                      : "Critical notifications stay until you dismiss them, even during Do Not Disturb."]
        ][u]
        post(text[0], text[1], urgency)
    }
    // The desktop's own notification (a failed action, a test), sent over D-Bus to this server like any app's
    function post(summary, body, urgency, icon, percent) {
        const u = ({ low: 0, normal: 1, critical: 2 })[urgency] ?? 1
        Quickshell.execDetached(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications", "--method", "org.freedesktop.Notifications.Notify",
            // "--": the -1 timeout at the end is a value, not an option
            "--", "Hyprism", "0", icon || "preferences-desktop-notification", summary, body, "[]", `{'urgency': <byte ${u}>` + (percent >= 0 ? `, 'value': <int32 ${percent}>` : "") + "}", "-1"])
    }
    // one of each kind, to see a design at work (Settings > Notifications)
    function show() {
        post("Stand-up in 5 minutes", "Weekly planning, room 2", "normal", "office-calendar")
        post("Copying holiday.zip", "1.2 GB of 1.9 GB", "normal", "folder-download", 64)
        post("Battery is low", "This is only a sample. Click it to close it.", "critical", "battery-caution")
    }

    function forget(n) {
        if (history.includes(n) && c.keepDays > 0)
            earlier = prune([Object.assign(record(n), { id: "earlier-" + n.id + "-" + Date.now(), closedAt: Date.now() })].concat(earlier))
        history = history.filter(x => x !== n)
        hidePopup(n)
        const t = Object.assign({}, times); delete t[n.id]; times = t
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        inlineReplySupported: true
        persistenceSupported: true
        keepOnReload: true
        onNotification: n => {
            n.tracked = true
            // kept over a reload, it can come again after the saved file was read: the saved copy goes, its time stays
            const back = root.history.find(x => x.savedId === n.id && root.same(x, n))
            if (back) root.history = root.history.filter(x => x !== back)
            const t = Object.assign({}, root.times); t[n.id] = back ? Number(back.time) || Date.now() : Date.now(); root.times = t
            n.closed.connect(() => root.forget(n))
            if (!n.transient) {
                root.history = [n].concat(root.history.filter(x => x !== n))
                for (const old of root.history.slice(Config.notifications.historyMax)) old.dismiss()
            }
            // muted apps, Do Not Disturb and screen sharing (except critical) only go to the notification centre;
            // a Focus mode lets its own apps through
            const held = root.sharing || root.c.dnd || root.scheduled || (Focus.dnd && !Focus.allows(root.appOf(n)))
            if (!root.muted(n) && (!held || n.urgency === NotificationUrgency.Critical)) {
                root.popups = [n].concat(root.popups.filter(x => x !== n))
                if (!n.hints?.["suppress-sound"]) root.playSound(root.soundOf(n))
            } else if (n.transient) n.expire()
        }
    }

    // notifications kept across a shell reload come back without a new onNotification
    Component.onCompleted: {
        const kept = server.trackedNotifications.values.slice().reverse()
        for (const n of kept) n.closed.connect(() => root.forget(n))
        history = kept.filter(n => !n.transient)
        started = true
        if (savedText !== null) restore()
    }

    // Earlier: within keepDays, at most historyMax; plain records get dismiss() to leave the list
    function same(n, r) { return n.appName === r.appName && n.summary === r.summary && n.body === r.body }
    function prune(list) {
        const from = Date.now() - c.keepDays * 86400000
        return list.filter(r => r.closedAt >= from).slice(0, c.historyMax)
                   .map(r => Object.assign(r, { actions: [], hints: ({}), dismiss: () => { earlier = earlier.filter(x => x !== r) } }))
    }
    function clearEarlier() { earlier = [] }

    // ---- saved history ----
    property bool restored: false   // nothing is written before the saved file is read, so it is never emptied
    function record(n) {
        const icon = src => typeof src === "string" && !src.startsWith("image://") ? src : ""   // the server's images don't outlive it
        return { id: n.id, appName: n.appName ?? "", appIcon: icon(n.appIcon), image: icon(n.image), desktopEntry: n.desktopEntry ?? "",
                 summary: n.summary ?? "", body: n.body ?? "", urgency: n.urgency ?? 1, time: timeOf(n) }
    }
    // merged once both the live notifications (kept over a reload) and the file are in, in whichever order they come
    property bool started: false
    property var savedText: null
    function restore() {
        let saved = [], file = null
        try { file = JSON.parse(savedText) } catch (e) {}
        if (Array.isArray(file)) saved = file   // the old file: the history alone
        else if (file && typeof file === "object") {
            saved = Array.isArray(file.history) ? file.history : []
            earlier = prune((Array.isArray(file.earlier) ? file.earlier : []).filter(r => r && typeof r === "object" && Number(r.closedAt)))
        }
        const t = Object.assign({}, times), out = []
        saved.forEach((r, i) => {
            if (typeof r !== "object" || !r) return
            const live = history.find(n => same(n, r))
            if (live) { t[live.id] = Number(r.time) || t[live.id]; return }   // kept over a reload: keep its age
            const n = Object.assign({ actions: [], hints: ({}) }, r, { id: "saved-" + i + "-" + r.time, savedId: r.id })
            n.dismiss = () => root.forget(n)
            t[n.id] = Number(r.time) || Date.now()
            out.push(n)
        })
        times = t
        history = history.concat(out).sort((a, b) => timeOf(b) - timeOf(a)).slice(0, Config.notifications.historyMax)
        restored = true
    }
    onHistoryChanged: if (restored) saveLater.restart()
    onEarlierChanged: if (restored) saveLater.restart()
    Timer { id: saveLater; interval: 500
            onTriggered: store.setText(JSON.stringify({ history: root.history.map(n => root.record(n)),
                                                        earlier: root.earlier.map(r => Object.assign(root.record(r), { closedAt: r.closedAt })) }, null, 1)) }
    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/hyprism/notifications.json"
        onLoaded: { root.savedText = text(); if (root.started) root.restore() }
        onLoadFailed: { root.savedText = "[]"; if (root.started) root.restore() }
    }

    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }

    GlobalShortcut { appid: "hyprism"; name: "notifications"; description: "Notification centre"; onPressed: NotificationCenter.toggle() }
    GlobalShortcut { appid: "hyprism"; name: "notifications-dnd"; description: "Do Not Disturb"; onPressed: root.toggleDnd() }
    IpcHandler {
        target: "notifications"
        function toggle(): void { NotificationCenter.toggle() }
        function dnd(): void { root.toggleDnd() }
        function clear(): void { root.clearAll() }
        function status(): string { return JSON.stringify({ count: root.history.length, unread: root.unread, dnd: root.dnd }) }
        // a test notification through this server: normal, or `testAs low|normal|critical`
        function test(): void { root.test("normal") }
        function testAs(urgency: string): void { root.test(urgency) }
    }

    // Banners
    PanelWindow {
        screen: Displays.popupScreen   // the main screen (Settings > Displays), else the one you work on
        // the corner (or edge centre) from Settings or the theme, kept clear of the bar
        readonly property string place: root.corner
        readonly property bool atBottom: place.startsWith("bottom")
        exclusionMode: ExclusionMode.Ignore
        anchors { top: !atBottom; bottom: atBottom; right: place.endsWith("right"); left: place.endsWith("left") }   // neither: centred
        margins { top: Theme.reserveTop + 10; bottom: Theme.reserveBottom + 10; right: Theme.reserveRight + 12; left: Theme.reserveLeft + 12 }
        implicitWidth: root.cardWidth
        // grouped: the last stack's peek
        implicitHeight: Math.max(1, list.contentHeight + (root.peeks ? Theme.spaceM + 2 : 0) + list.anchors.bottomMargin)
        exclusiveZone: 0
        color: "transparent"
        // held while the Control Center or the notification centre is open: they'd land on it, and the
        // notification centre lists them anyway
        visible: (root.popups.length > 0 || list.count > 0) && !ControlCenter.open && !NotificationCenter.open
        WlrLayershell.namespace: "qs-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        // typing a reply needs the keyboard; only then, so a banner never takes it otherwise
        WlrLayershell.keyboardFocus: root.shown.some(n => n?.hasInlineReply) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        ListView {
            id: list
            anchors.fill: parent
            HoverHandler { id: overList }
            // grouped: room for a folded stack peeking out underneath
            spacing: root.between
            interactive: false
            model: ScriptModel { values: root.shown }

            // root.effect, out the way it came (reduced motion: Theme.moves off, so only the fades are left):
            //   drop   from the corner's edge a little, with a fade (Theme.travel, its curve): the default
            //   slide  in from the screen's side
            //   fade   a fade
            //   scale  grows from smaller with a fade
            //   none   just there
            readonly property real side: root.corner.endsWith("left") ? -1 : 1   // the screen edge a slide comes from
            add: ({ drop: dropIn, slide: slideIn, fade: fadeIn, scale: scaleIn })[root.effect] ?? null
            remove: ({ slide: slideOut, scale: scaleOut, none: null })[root.effect] ?? fadeOut
            property Transition dropIn: Transition { ParallelAnimation {
                NumberAnimation { property: "y"; from: (root.corner.startsWith("bottom") ? 1 : -1) * Theme.travel; duration: Theme.enter
                                  easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.enter; easing.type: Theme.easing }
            } }
            property Transition slideIn: Transition { ParallelAnimation {
                NumberAnimation { property: "x"; from: Theme.moves ? list.side * list.width : 0; to: 0; duration: Theme.enter; easing.type: Theme.easing }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.enter; easing.type: Theme.easing }
            } }
            property Transition fadeIn: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.enter } }
            property Transition scaleIn: Transition { ParallelAnimation {
                NumberAnimation { property: "scale"; from: Theme.moves ? 0.85 : 1; to: 1; duration: Theme.enter; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.enter; easing.type: Theme.easing }
            } }
            property Transition fadeOut: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.exit } }
            property Transition slideOut: Transition { ParallelAnimation {
                NumberAnimation { property: "x"; to: Theme.moves ? list.side * list.width : 0; duration: Theme.exit; easing.type: Theme.easing }
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.exit }
            } }
            property Transition scaleOut: Transition { ParallelAnimation {
                NumberAnimation { property: "scale"; to: Theme.moves ? 0.85 : 1; duration: Theme.exit; easing.type: Theme.easing }
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.exit }
            } }
            // moving over stops a card's entrance halfway: finish it too, or a burst leaves see-through ones behind
            displaced: Transition {
                NumberAnimation { property: "y"; duration: Theme.anim; easing.type: Theme.easing }
                NumberAnimation { property: "x"; to: 0; duration: Theme.anim; easing.type: Theme.easing }
                NumberAnimation { properties: "opacity,scale"; to: 1; duration: Theme.anim; easing.type: Theme.easing }
            }

            delegate: NotificationCard {
                id: banner
                required property Notification modelData
                required property int index
                width: list.width
                first: index === 0
                last: index === list.count - 1
                notification: modelData
                banner: true
                stacked: root.waiting(modelData)

                Timer {
                    id: life
                    readonly property int ms: root.timeoutOf(banner.modelData)
                    running: ms > 0 && !banner.hovered && !overList.hovered   // the pointer on one holds them all: none slips away while you read
                    interval: Math.max(1, ms)
                    onTriggered: root.expire(banner.modelData)
                }
                NumberAnimation on timeLeft {   // dial: the ring runs out with the timer, and is full again while you read
                    running: root.c.style === "dial" && Theme.animate && life.running
                    from: 1; to: 0; duration: life.interval
                    onStopped: banner.timeLeft = 1
                }
            }
        }
    }
}
