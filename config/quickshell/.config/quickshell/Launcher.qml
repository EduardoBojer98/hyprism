pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import "HomeStep.js" as HomeStep

// Spotlight (Super): always centred horizontally on the screen the mouse pointer is on, its top a fifth down the screen (Launchpad:
// the whole screen). Never joined to the bar, the island or a bar button. A search pill plus four round buttons, like macOS Tahoe:
//   Search    opens on the apps grid; typing switches to results ranked by group in the order set
//             in Settings (default: apps, files, calculator, settings, actions, web)
//   Apps      every application as a grid, filtered by category chips and by what you type
//   Files     files and folders only        Actions   system and custom actions only
//   Clipboard the clipboard history inside this panel (or the Super+V popup, per Settings)
// Keys: type · ↑↓ (←→ in Apps) move · PgUp/PgDn jump between result groups · Enter open · Tab next mode · Esc close
// Look (Settings > Search & Launcher > Style): the theme's own (its launcher block in theme.json) or one of
// `styles` below. A style picks only shape and place; colours and fonts stay the theme's, so each works in every theme.
Singleton {
    id: root

    // placement, view, header, width, select, prompt: as in a theme's launcher block (Themes.qml). The style's own:
    // split (search pill and buttons as separate glass), corners (theme | sharp | round), field (search height px),
    // dim, fill (the panel's share of the free height; 0 = as tall as its content), icon (apps grid),
    // mono (rows and typing in the mono face). Config.launcher.style names one, or "theme". A theme's block adds
    // labels (plain | rule: section headings as a ruled line). Apps per row is yours (Config.launcher.columns).
    // Each style is its own way of working, not only a place: `rows` (standard | compact: one line, small icons |
    // cards: tall rows, big icons | text: no icons, a kind column), `home` (the suggestions it shows: glance,
    // frequent, recent, quick) and `bare` (Launchpad: icons straight on the dimmed screen, no sheet; dark themes).
    readonly property var styles: ({
        spotlight: { name: "Spotlight", about: "One compact search bar that grows into results",
                     placement: "center", view: "home", header: "none", width: 680, select: "wash", prompt: "",
                     split: true, corners: "round", field: 64, dim: 0, rows: "standard", spot: true,
                     home: ["frequent", "recent", "quick"],
                     placeholder: "Spotlight Search", queryLight: true },
        panel:     { name: "Panel", about: "Wider, with a preview and its actions beside the results",
                     placement: "center", view: "home", header: "none", width: 860, select: "wash", prompt: "",
                     split: true, corners: "round", field: 64, dim: 0.12, rows: "standard", spot: true, pane: true,
                     home: ["frequent", "recent", "quick"],
                     placeholder: "Search apps, files, actions" },
        launchpad: { name: "Launchpad", about: "Every app as big icons over the whole darkened screen; typing filters them",
                     placement: "fullscreen", view: "grid", header: "none", width: 1320, select: "wash", prompt: "",
                     split: true, bare: true, corners: "round", field: 40, dim: 0.72, fill: 0.9, icon: 76, rows: "cards",
                     placeholder: "Search", hints: false,
                     home: ["frequent", "recent", "quick"] },
    })
    readonly property var styleIds: Object.keys(styles)
        readonly property var preset: styles[Config.launcher.style] ?? styles.spotlight

    // The look comes from the style or the theme; your behaviour options (web search, files, actions, order,
    // recent, clipboard) from Config.launcher.
    readonly property var rl: preset ?? Theme.current.launcher
    // the theme's structure (theme.json launcher.layout): grid (Lumen: one glass sheet, a Recent row, bare app
    // icons, a soft wash) | sheet (Poster: the query as a display header, big rows with a tag,
    // an inverse block on a hard shadow, a first-letter index) | prompt (Monolith: a ❯ line, numbered text rows, a >
    // marker, matches in accent, [enter] hints). A style from Settings brings its own structure instead.
    readonly property string layout: preset ? "" : Theme.current.launcher.layout ?? ""
    readonly property real screenW: popup.targetScreen?.width ?? 1600
    readonly property real screenH: popup.targetScreen?.height ?? 1000
    // your adjustments over the style (Settings > Search & Launcher > Adjust)
    readonly property real size: (Config.launcher.size || 100) / 100
    readonly property string rows: Config.launcher.rows !== "style" ? Config.launcher.rows : rl.rows ?? (rl.prompt ? "compact" : "standard")
    // Spotlight and Panel: the scopes as a row of tabs under the field, one-line rows (LauncherLine) with a sliding
    // highlight, a detail pane in Panel (LauncherSpotResults, LauncherDetail); Launchpad keeps its own lists
    readonly property bool spot: preset?.spot ?? false
    // the detail pane for the selected result: beside the results and the suggestions
    readonly property bool pane: (preset?.pane ?? false) && (view === "home" ? homeItems.length > 0 : ["search", "files", "actions"].includes(view) && listModel.length > 0)
    // Launchpad: always the whole screen, apps straight on a dark scrim (every theme), typing filters them
    readonly property bool pad: preset?.bare ?? false
    readonly property bool bare: pad && view === "apps"
    // the lines on the suggestions and in the results: their height, by the row look you picked, and their corners
    readonly property int lineHeight: rows === "compact" ? 34 : rows === "cards" ? 54 : rows === "text" ? 34 : 42
    readonly property real lineRadius: corner === 0 ? 0 : Theme.radiusSmall
    readonly property int scopeHeight: spot ? Math.max(30, Theme.hit) + Theme.spaceM : 0
    // what Enter does with the selected thing
    readonly property string verb: ({ Calculator: "Copy", tz: "Copy", Actions: "Run", Command: "Run", Web: "Search" })[picked?.kind] ?? "Open"
    readonly property bool hints: Config.launcher.hints && (rl.hints ?? true)
    readonly property var homeSections: (rl.home ?? ["glance", "frequent", "recent", "quick"]).filter(h => Config.launcher.home.includes(h))
    // at most five frequent apps and three recent items; the quick actions are your own shortcuts, all of them shown
    readonly property var homeParts: {
        const all = { frequent: Search.frequentApps, recent: Search.recentItems, quick: Search.quickActions }
        const out = {}
        for (const h of homeOrder) out[h] = homeSections.includes(h) ? (h === "quick" ? all[h] : all[h].slice(0, h === "frequent" ? 5 : 3)) : []
        return out
    }
    readonly property var homeOrder: ["frequent", "recent", "quick"]   // as the home view draws them, which is the keyboard's order too
    // the quick actions in one row, or in rows of three
    readonly property int quickCols: Math.max(1, homeParts.quick.length <= 4 ? homeParts.quick.length : 3)
    // where a home section starts in keyboard order
    function homeOffset(h) { return homeOrder.slice(0, homeOrder.indexOf(h)).reduce((n, k) => n + homeParts[k].length, 0) }
    function homeStep(dx, dy) { return HomeStep.step(homeIndex, dx, dy, homeOffset("quick"), homeParts.quick.length, quickCols) }
    // a result's title with the typed letters in accent (prompt): the first run that matches, else each letter in
    // order (initials); StyledText, so the title is escaped
    function marked(title, q) {
        const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        const t = String(title ?? ""), low = t.toLowerCase(), on = "<font color='" + Theme.accent + "'>", off = "</font>"
        q = String(q ?? "").trim().toLowerCase()
        if (!q) return esc(t)
        const at = low.indexOf(q)
        if (at >= 0) return esc(t.slice(0, at)) + on + esc(t.slice(at, at + q.length)) + off + esc(t.slice(at + q.length))
        let out = "", j = 0
        for (let n = 0; n < t.length; n++) {
            if (j < q.length && low[n] === q[j]) { out += on + esc(t[n]) + off; j++ } else out += esc(t[n])
        }
        return j === q.length ? out : esc(t)
    }
    // the sheet's index: a result's first letter, shown only where it changes down the list
    function initial(item, prev) {
        const a = String(item?.title ?? "").charAt(0).toUpperCase(), b = String(prev?.title ?? "").charAt(0).toUpperCase()
        return a === b ? "" : a
    }
    readonly property var look: Object.assign({}, Config.launcher, {
        placement: pad ? "fullscreen" : "center",
        // one sheet with the search field in it; only a style that asks for it (Spotlight, Launchpad) splits them
        style: "unified",
        width: pad ? Math.min(rl.width * size, screenW - 80) : Math.min((rl.width > 0 ? rl.width : 680) * size, 1100, screenW - Theme.spaceL * 2),
        field: Math.round((preset?.field ?? (layout === "sheet" ? Theme.fontHero * 2.1 : layout === "grid" ? 64 : rl.header === "query" ? 64 : Math.round(Theme.body * 3.5))) * Math.sqrt(size)),
        corners: Config.launcher.corners !== "style" ? Config.launcher.corners
               : preset && preset.corners !== "theme" ? preset.corners : layout === "grid" ? "round" : Theme.radius === 0 ? "sharp" : Theme.radius >= 14 ? "round" : "soft",
        selection: "accent",
        // a light dim behind it, never a blur (Hyprland skips blur under see-through layers, rules.lua)
        dim: Config.launcher.dim !== "style" ? ({ none: 0, light: 0.15, dark: Math.max(0.45, preset?.dim ?? 0) })[Config.launcher.dim] ?? 0.15
           : preset?.dim ?? 0.12,
        fill: pad ? preset?.fill ?? 0 : Math.min(preset?.fill ?? 0, 0.6),
        columns: Config.launcher.columns,
        icon: Math.round((preset?.icon ?? Theme.iconApp) * Math.sqrt(size)),
        startView: rl.view === "grid" || rl.view === "start" ? "apps" : rl.view === "inline" ? "search" : "home"
    })
    readonly property bool unified: look.style === "unified"
    readonly property bool bigQuery: rl.header === "query" || layout === "sheet"   // Poster: the query set large
    // Monolith: section headings as a ruled line in accent2; the theme's type, so it holds in every style
    readonly property bool ruled: (Theme.current.launcher.labels ?? "plain") === "rule"
    readonly property string rowFont: preset?.mono ? Theme.monoFont : Theme.font
    readonly property color surface: Theme.menu   // the opaque glass panels with text use: the launcher is all text
    readonly property real corner: look.corners === "sharp" ? 0 : look.corners === "round" ? Math.max(Theme.radiusLarge, 18) : Theme.radiusLarge
    // the most the panel under the search field can take: from where CursorPopup.place() puts the top down to the dock
    readonly property real top: Math.max(popup.topReserve, screenH * (pad ? 0.1 : 0.2))
    readonly property real room: Math.max(180, screenH - popup.bottomReserve - top - look.field - scopeHeight - (unified ? 0 : Theme.spaceS))   // a floor for tiny screens
    // the selected row, the theme's way: a soft accent tint (glass themes) or a solid accent block with
    // inverted text (the flat and terminal themes)
    // (a prompt keeps a tint, so its matches in accent still read on the selected row)
    readonly property bool inverse: layout === "sheet" || layout !== "grid" && layout !== "prompt" && (rl.select ?? "wash") === "inverse"
    readonly property color selection: inverse ? Theme.accent : Theme.accentWash
    readonly property color selText: inverse ? Theme.accentText : Theme.text
    readonly property color selSub: inverse ? Qt.alpha(Theme.accentText, 0.78) : Theme.subtext
    readonly property string prompt: rl.prompt ?? ""     // a typed prompt instead of the lens (terminal themes)

    // hint: the placeholder after the mode's token in the search field (LauncherHeader), so it can be short
    readonly property var modes: [
        { id: "apps",    name: "Applications", short: "Apps", glyph: "\u{F003B}", hint: "Filter apps" },
        { id: "files",   name: "Files",        short: "Files", glyph: "\u{F024B}", hint: "Find a file" },
        { id: "actions", name: "Actions",      short: "Actions", glyph: "\u{F0E7}",  hint: "Filter actions" },
        { id: "clip",    name: "Clipboard",    short: "Clipboard", glyph: "\u{F014C}", hint: "Filter the history" },
    ]
    property string mode: "search"            // search | apps | files | actions | clip
    // What the panel shows: an empty search opens on suggestions or the apps grid (Config.launcher.startView)
    readonly property string startView: Config.launcher.startView === "theme" ? look.startView : Config.launcher.startView
    readonly property string view: pad && mode === "search" ? "apps"
                                 : mode === "search" && Search.query.trim() === "" && startView !== "search" ? startView : mode
    // home view, in keyboard order: frequent apps, then recent items, then quick actions
    readonly property var homeItems: homeOrder.reduce((all, h) => all.concat(homeParts[h]), [])
    property int homeIndex: 0
    // Only a pointer that moves selects: a row that appears or scrolls under a resting one must not take Enter
    property var pointer: null
    property bool byPointer: false   // while it selects: the lists scroll after the keys only, or they would creep under it
    function point(area, select) {
        const p = area.mapToItem(null, area.mouseX, area.mouseY), was = pointer
        pointer = p
        if (was === null || (Math.abs(p.x - was.x) < 1 && Math.abs(p.y - was.y) < 1)) return
        byPointer = true
        select()
        byPointer = false
    }
    property string category: "All"
    property bool open: popup.open
    // open, or drawn unseen for the one warm-up after start (CursorPopup.prewarm): the home view's lists build then too
    readonly property bool live: popup.open || popup.warming
    // the parts' controls, reached by the key handling and the mode switch
    property alias field: pill.input
    property alias results: panel.results
    property alias grid: panel.grid
    property alias clipView: panel.clipView
    readonly property alias appMenu: menu   // the right-click menu, for the detail pane's "More"

    function show(m) {
        mode = m || "search"
        category = "All"
        expanded = []
        field.text = ""
        homeIndex = 0
        pointer = null
        Calendar.now = new Date()
        if (mode === "clip") Clipboard.prepare()   // the clip list is read only when it is shown: opening stays instant
        if (Anchor.fresh) Anchor.at = 0   // a bar or dock click opens it like a shortcut: where the pointer is (CursorPopup.free)
        popup.show()
    }
    function close() { popup.hide() }
    function toggle() { if (popup.open) popup.hide(); else show("search") }
    function setMode(m) {
        if (m === "clip" && !Config.launcher.clipboardInside) { popup.hide(); Clipboard.toggle(); return }
        enter(mode === m ? "search" : m)
    }
    function cycleMode() {
        const order = ["search", "apps", "files", "actions"].concat(Config.launcher.clipboardInside ? ["clip"] : [])
        enter(order[(order.indexOf(mode) + 1) % order.length])
    }
    // the text is kept between search modes, but the clipboard filters on its own text
    function enter(m) {
        const clipSwitch = (m === "clip") !== (mode === "clip")
        mode = m
        if (m === "clip") Clipboard.prepare()
        if (clipSwitch) { field.text = ""; Clipboard.filter = ""; Search.query = "" }
        if (m === "clip") clipView.reset()
        results.currentIndex = 0
        grid.currentIndex = 0
        confirmFor = null
        field.forceActiveFocus()
    }
    Binding { target: Search; property: "fileMode"; value: root.open && root.mode === "files" }

    // Hyprland's binds call these (hl.dsp.global("hyprism:…")): the key reaches the shell at once, no process per press
    GlobalShortcut { appid: "hyprism"; name: "launcher"; description: "Spotlight"; onPressed: root.toggle() }
    // tapping Super: a release bind, and Hyprland sends a release bind's global only as "released". It forgets which keys were
    // pressed meanwhile when its config reloads, and sends it after any hold, so only a short press counts as a tap
    property double superAt: 0
    GlobalShortcut { appid: "hyprism"; name: "super-down"; description: "Super pressed"; onPressed: root.superAt = Date.now() }
    GlobalShortcut { appid: "hyprism"; name: "launcher-tap"; description: "Spotlight (tap Super)"; onReleased: if (Date.now() - root.superAt < 400) root.toggle() }
    GlobalShortcut { appid: "hyprism"; name: "launcher-files"; description: "Spotlight: files"; onPressed: root.show("files") }
    GlobalShortcut { appid: "hyprism"; name: "launcher-apps"; description: "All applications"; onPressed: root.show("apps") }
    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
        function apps(): void { root.show("apps") }
        function files(): void { root.show("files") }
        function clipboard(): void { Clipboard.toggle() }
        function search(text: string): void { root.show("search"); field.text = text }
        function mode(m: string): void { root.show("search"); if (m !== "search") root.setMode(m) }
    }

    // ---- data for the current mode -------------------------------------------------------------
    readonly property var categories: ["All", "Development", "Internet", "Office", "Graphics", "Multimedia", "Games", "Utilities", "System"]
    readonly property var categoryOf: ({ Development: ["Development", "IDE"], Internet: ["Network", "WebBrowser", "Email", "Chat"],
        Office: ["Office"], Graphics: ["Graphics"], Multimedia: ["AudioVideo", "Audio", "Video"], Games: ["Game"],
        Utilities: ["Utility", "Accessories"], System: ["System", "Settings"] })

    // the visible apps by name: sorted once per change of the app list, not on every keystroke or category
    readonly property var appsByName: DesktopEntries.applications.values.filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var appGrid: {
        const q = Search.query.trim().toLowerCase()
        return appsByName
            .filter(e => category === "All" || (categoryOf[category] ?? []).some(c => e.categories.includes(c)))
            .filter(e => !q || Search.match(e.name, q) > 0 || Search.match(e.genericName, q) > 0)
    }

    // Launchpad's own order: your arrangement (Config.launcher.padLayout: app ids and folders { name, apps: [ids] }),
    // then the apps it doesn't hold yet, by name. Apps gone are dropped; a folder left with one app is that app.
    // Entries: { app } or { folder: name, apps: [DesktopEntry] } (LauncherPad.qml)
    readonly property var padEntries: {
        const all = appsByName
        const byId = new Map(all.map(e => [e.id, e])), used = new Set(), out = []
        const take = id => { const e = byId.get(id); if (!e || used.has(id)) return null; used.add(id); return e }
        for (const it of Array.from(Config.launcher.padLayout ?? [])) {
            if (typeof it === "string") { const e = take(it); if (e) out.push({ app: e }) }
            else if (it) {
                const apps = Array.from(it.apps ?? []).map(take).filter(e => e)
                if (apps.length > 1) out.push({ folder: String(it.name || "Folder"), apps: apps })
                else if (apps.length === 1) out.push({ app: apps[0] })
            }
        }
        return out.concat(all.filter(e => !used.has(e.id)).map(e => ({ app: e })))
    }

    // groups opened in place by "Show all N" (Spotlight)
    property var expanded: []
    readonly property int groupCap: 5
    readonly property var listModel: {
        if (mode === "files") return Search.fileResults(Search.query.trim().toLowerCase())
        if (mode === "actions") return Search.actionList(Search.query.trim())
        const all = Search.results.slice(0, Config.launcher.maxResults)
        if (!spot) return all
        // Spotlight: at most groupCap rows a group (the top hit aside), then one "Show all N" row that opens the group
        const g = r => Search.groupOf[r.kind] ?? r.kind, total = {}, seen = {}, out = []
        all.forEach((r, i) => { if (i > 0) total[g(r)] = (total[g(r)] ?? 0) + 1 })
        all.forEach((r, i) => {
            const k = g(r)
            if (i === 0 || expanded.includes(k) || total[k] <= groupCap) { out.push(r); return }
            seen[k] = (seen[k] ?? 0) + 1
            if (seen[k] <= groupCap) out.push(r)
            if (seen[k] === groupCap) out.push({ key: "more:" + k, more: true, grp: k, kind: r.kind, title: "Show all " + total[k], subtitle: String(total[k] - groupCap) + " more" })
        })
        return out
    }

    function activate(r) {
        if (!r) return
        if (r.more) { const i = results.currentIndex; expanded = expanded.concat([r.grp]); Qt.callLater(() => { results.currentIndex = i }); return }   // the model resets: stay on the row
        if (r.confirm) { confirmFor = r; return }
        popup.hide()
        Search.activate(r)
    }
    property var confirmFor: null          // an action marked "ask first"
    function confirm() { const r = confirmFor; confirmFor = null; popup.hide(); if (r) Search.activate(r) }
    // Quick Look: the selected result's file or folder ("" for anything else); Space opens it once you've moved with the arrows
    property bool browsed: false
    // the selected result (home or list), for the foot and the detail pane
    readonly property var picked: view === "home" ? homeItems[homeIndex] ?? null
        : ["search", "files", "actions"].includes(view) ? listModel[results.currentIndex] ?? null : null
    function selectedPath() {
        const r = view === "home" ? homeItems[homeIndex] : view === "search" || view === "files" ? listModel[results.currentIndex] : null
        return r?.key?.startsWith("file:") ? r.key.slice(5) : ""
    }
    // the quieter text after a title; for a file the folder it is in, from your home folder on
    function about(r) {
        if (!r?.key?.startsWith("file:")) return r?.subtitle ?? ""
        const home = Quickshell.env("HOME"), dir = r.key.slice(5).replace(/\/[^/]*\/?$/, "") || "/"
        return dir === home || dir.startsWith(home + "/") ? "~" + dir.slice(home.length) : dir
    }
    // an action run from elsewhere (a hot corner, a shortcut) that asks first: the launcher opens to ask
    function ask(r) { if (!popup.open) show("search"); confirmFor = r }
    // the right-click menu for an app: a DesktopEntry, or a result that carries one (anything else has no menu)
    function menuFor(r, item, x, y) { const e = r?.entry ?? (r?.execute ? r : null); if (e) menu.openFor(e, item, x, y) }

    Connections { target: Clipboard; function onPasted() { popup.hide() } }

    // ---- window --------------------------------------------------------------------------------
    CursorPopup {
        id: popup
        name: "launcher"
        placement: root.look.placement
        free: true   // never beside or hanging from a bar or dock item
        boxWidth: root.look.width
        prewarm: true   // the first open after the shell starts is as fast as the rest
        boxHeight: pill.height + (panel.visible ? panel.height + panel.anchors.topMargin : 0)
        dim: root.look.dim
        darkScrim: root.pad
        focusItem: field
        onClosed: { field.text = ""; root.confirmFor = null; menu.entry = null; if (QuickLook.inLauncher) QuickLook.close() }
        onOpenChanged: Actions.watch("launcher", popup.open)   // toggles show their real state

        // unified: one card behind the search field and the results
        Glass {
            visible: root.unified
            width: parent.width
            height: popup.boxHeight
            radius: root.corner
            color: hung ? "transparent" : root.surface   // hanging from the top edge: the notch is the card
            Rectangle {
                visible: panel.visible && !root.spot   // the tabs part them already
                anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: pill.height }
                height: 1
                color: Theme.stroke
            }
        }

        LauncherHeader { id: pill; width: root.pad ? Math.min(420, parent.width) : parent.width; x: (parent.width - width) / 2 }

        LauncherPanel {
            id: panel
            anchors { top: pill.bottom; topMargin: root.unified ? 0 : Theme.spaceS; left: parent.left; right: parent.right }
        }

        LauncherMenu { id: menu; z: 10; width: parent.width; height: popup.boxHeight }

        // Quick Look over the launcher, on the whole screen; the search field keeps the keyboard (LauncherHeader)
        Item {
            parent: popup.overlay
            anchors.fill: parent
            visible: opacity > 0
            opacity: QuickLook.inLauncher ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: QuickLook.inLauncher ? Theme.enter : Theme.exit; easing.type: Theme.easing } }
            Rectangle { anchors.fill: parent; color: "black"; opacity: 0.35 }   // palette: a scrim, the same in every theme
            MouseArea { Accessible.ignored: true; anchors.fill: parent; enabled: QuickLook.inLauncher; onClicked: QuickLook.close() }   // click beside it: Esc does the same
            QuickLookView {
                id: quickSheet
                width: Math.min(1100, parent.width * 0.72)
                height: Math.min(820, parent.height * 0.78)
                anchors.centerIn: parent
                path: QuickLook.inLauncher ? QuickLook.path : ""
                scale: QuickLook.inLauncher || !Theme.moves ? 1 : 0.96
                Behavior on scale { NumberAnimation { duration: Theme.enter; easing.type: Theme.easing } }
                MouseArea { Accessible.ignored: true; anchors.fill: parent; z: -1 }   // clicks on the sheet don't close it
            }
        }
    }
}
