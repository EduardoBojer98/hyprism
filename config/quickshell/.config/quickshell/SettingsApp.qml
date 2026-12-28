pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC

// The Settings app: one glass window with a sidebar of groups, each opening into its pages (a
// submenu in the sidebar, or tabs when the window is narrow); one page shows at a time.
// Open with Super+I, the Control Center's gear, the launcher ("Settings"), or
// `qs ipc call settings open [group or page]`.
Singleton {
    id: root

    property bool open: false
    property bool sheetOpen: false
    property Item sheetHost                 // the layer over the Settings window that a SettingsSheet opens in
    signal osdDemo(var sample)               // Settings > On-Screen Display: Osd.qml shows it, { icon, level, label, lock }
    property string section: "home"   // the group open in the sidebar
    property string pageId: "home"    // the page shown

    // The sidebar: groups like a normal desktop's settings, each with one or more pages.
    // Page ids still work everywhere (show("sound"), `qs ipc call settings open bluetooth`).
    // Adding a setting: put its row on the page it belongs to (SettingsPage<Id>.qml) and a word for
    // it in that page's `keys` below, so search finds it. Adding a page: a SettingsPage<Id>.qml, an
    // entry in allSections, and its id in one group here.
    readonly property var allGroups: [
        { id: "home",       name: "Home",                  glyph: "\u{F02DC}", pages: ["home"] },
        { id: "network",    name: "Network",               glyph: "\u{F05A9}", pages: ["network", "vpn", "bluetooth", "phone"] },
        { id: "appearance", name: "Appearance",            glyph: "\u{F03D8}", pages: ["appearance", "fonts", "wallpaper", "icons", "windowlook"] },
        { id: "desktop",    name: "Desktop",               glyph: "\u{F10A9}", pages: ["bar", "dock", "widgets", "controlcenter", "weather", "calendar"] },
        { id: "windows",    name: "Windows & Workspaces",  glyph: "\u{F05AF}", pages: ["windows", "workspaces", "missioncontrol", "hotcorners", "apprules"] },
        { id: "notify",     name: "Notifications & Focus", glyph: "\u{F009A}", pages: ["notifications", "focus", "osd"] },
        { id: "display",    name: "Displays",              glyph: "\u{F0379}", pages: ["displays", "nightlight", "monitor"] },
        { id: "sound",      name: "Sound",                 glyph: "\u{F057E}", pages: ["sound"] },
        { id: "input",      name: "Keyboard & Mouse",      glyph: "\u{F030C}", pages: ["input", "keybinds", "mouse", "touch"] },
        { id: "power",      name: "Power & Lock",          glyph: "\u{F0079}", pages: ["power", "idle", "lockscreen", "powermenu", "asus"] },
        { id: "applications", name: "Apps",                glyph: "\u{F003B}", pages: ["installed", "apps", "startup", "terminal"] },
        { id: "tools",      name: "Search & Tools",        glyph: "\u{F0349}", pages: ["launcher", "actions", "clipboard", "capture"] },
        { id: "care",       name: "Privacy & Accessibility", glyph: "\u{F0483}", pages: ["privacy", "accessibility"] },
        { id: "system",     name: "System",                glyph: "\u{F02FD}", pages: ["about", "updates", "storage", "language", "datetime", "account"] },
    ]
    // Pages that became part of another one: their ids still open it, at that group (shortcuts, history, scripts keep working)
    readonly property var moved: ({ cursor: ["icons", "Cursor theme"], sysmonitor: ["bar", "System monitor"], lockGroup: ["lockscreen", ""] })
    function pageOf(id) { return allSections.find(p => p.id === (moved[id]?.[0] ?? id)) }
    readonly property var shownPages: allSections.filter(p => sections.some(g => g.pages.includes(p.id)))
    // ASUS Hardware only with asusctl; Touch & Tablet only with a touchscreen or the on-screen keyboard
    readonly property var sections: allGroups.map(g => Object.assign({}, g, { pages: g.pages.filter(p => (p !== "asus" || Machine.asus) && (p !== "touch" || Inputs.hasTouchscreen || Osk.installed)) }))
    readonly property var currentGroup: sections.find(g => g.id === section) ?? sections[0]
    function pageName(id) { return allSections.find(p => p.id === id)?.name ?? "" }
    function pageTitle(id) { return Tr.t(pageName(id)) }

    // Pages: what each SettingsPage<Id>.qml is called, and the words search finds it by (Spotlight searches these too)
    readonly property var allSections: [
        { id: "home",          name: "Home",                glyph: "\u{F02DC}", keys: "overview status start recent attention" },
        { id: "appearance",    name: "Theme",             glyph: "\u{F03D8}", keys: "theme look colour accent corners animations motion reduce dark light mode night day window rounding color colors gray grey" },
        { id: "fonts",         name: "Fonts",               glyph: "\u{F0284}", keys: "font fonts text size typeface letters custom install add ttf otf download google unreadable boxes scale bigger" },
        { id: "wallpaper",     name: "Wallpaper",           glyph: "\u{F02E9}", keys: "background picture slideshow blur folder colours accent follow wallpaper" },
        { id: "icons",         name: "Icons & Cursor",      glyph: "\u{F0BC1}", keys: "icon theme papirus tray cursor pointer mouse size" },
        { id: "terminal",      name: "Terminal",            glyph: "\u{F018D}", keys: "terminal ghostty shell fish cursor blink animation trail pulse opacity padding prompt transient greeting fastfetch pokemon" },
        { id: "bar",           name: "Menu Bar",            glyph: "\u{F0E7F}", keys: "panel top bottom left right position size floating items widgets clock seconds date 24-hour window title monitor hide autohide hidden status preset layout screen screens save item settings icon label format click right-click scroll tooltip warn critical interval sysinfo readings system monitor cpu memory gpu temperature sensors task manager" },
        { id: "dock",          name: "Dock",                glyph: "\u{F0A1F}", keys: "taskbar pinned apps icon size hide automatically running windows pictures position monitor mark indicator dot line bar ring diamond widgets" },
        { id: "lockscreen",    name: "Lock Screen",         glyph: "\u{F033E}", keys: "lock design style horizon tiles column modules greeting clock date avatar user picture blur brightness widgets battery media layout lock after password" },
        { id: "controlcenter", name: "Control Center",      glyph: "\u{F0493}", keys: "quick settings tiles toggles sliders blocks layout orbs rows shelf shortcuts arrange resize" },
        { id: "notifications", name: "Notifications",       glyph: "\u{F009A}", keys: "do not disturb dnd design style tile capsule feed cover dial ring bubble chat look progress sound banners history muted apps" },
        { id: "osd",           name: "On-Screen Display",   glyph: "\u{F057E}", keys: "osd pop-up popup volume brightness microphone mic mute caps lock keyboard layout position size design style bar tile fill column" },
        { id: "focus",         name: "Focus",               glyph: "\u{F0594}", keys: "focus modes work call meeting sleep do not disturb dnd allow apps schedule wallpaper night light caffeine concentrate quiet" },
        { id: "launcher",      name: "Search & Launcher",   glyph: "\u{F0349}", keys: "spotlight apps files web search actions" },
        { id: "actions",       name: "Actions",             glyph: "\u{F140B}", keys: "actions buttons toggles commands scripts snippets custom run sequence terminal shell" },
        { id: "clipboard",     name: "Clipboard",           glyph: "\u{F014C}", keys: "copy paste history images restart reboot passwords pinned clear" },
        { id: "capture",       name: "Screenshots",         glyph: "\u{F0100}", keys: "screenshot screen capture print annotate satty record recording video audio folder delay" },
        { id: "weather",       name: "Weather",             glyph: "\u{F0595}", keys: "city forecast celsius fahrenheit" },
        { id: "widgets",       name: "Widgets",             glyph: "\u{F056E}", keys: "widget panel side pin pinned desktop background sidebar notes to-do timer world clock time zone batteries storage dashboard photos habits countdown apps github resize arrange grid" },
        { id: "calendar",      name: "Calendar",            glyph: "\u{F00ED}", keys: "holidays week numbers moon first day" },
        { id: "missioncontrol", name: "Mission Control",     glyph: "\u{F0570}", keys: "overview expose windows workspaces screens monitors exposé new workspace click" },
        { id: "hotcorners",    name: "Hot Corners",         glyph: "\u{F0A1C}", keys: "corner action" },
        { id: "windows",       name: "Window Behaviour",    glyph: "\u{F05AF}", keys: "layout tiling dwindle master scrolling focus follows mouse split snap gestures swipe alone single gaps full screen hide pointer cursor wide" },
        { id: "windowlook",    name: "Window Look",         glyph: "\u{F03D8}", keys: "title bars opacity dim inactive border frame transparent gaps spacing shadow blur rainbow thickness" },
        { id: "apprules",      name: "App Rules",           glyph: "\u{F0493}", keys: "float pin workspace rule open app always on top" },
        { id: "displays",      name: "Displays",             glyph: "\u{F0379}", keys: "preset presets identify main screen switch monitor resolution scale rotation refresh arrangement display screen hdmi external projector brightness vrr adaptive sync freesync gsync hdr highest refresh rate xwayland" },
        { id: "nightlight",    name: "Night Light",         glyph: "\u{F0594}", keys: "warm blue light filter evening sunset sunrise temperature eyes schedule redshift" },
        { id: "workspaces",    name: "Workspaces",          glyph: "\u{F0570}", keys: "workspace workspaces dynamic fixed persistent start starter starts on login default per assign name rename follow screen monitor display virtual desktop" },
        { id: "monitor",       name: "Shared Monitor",      glyph: "\u{F0E58}", keys: "ddc input switch kvm mirror" },
        { id: "input",         name: "Keyboard",            glyph: "\u{F030C}", keys: "layout serbian latin repeat keyboard layout language caps lock escape num lock numlock typing" },
        { id: "mouse",         name: "Mouse & Touchpad",    glyph: "\u{F037D}", keys: "mouse touchpad trackpad pointer sensitivity speed acceleration flat left-handed left handed natural scroll wheel tap gestures swipe fingers logitech solaar" },
        { id: "touch",         name: "Touch & Tablet",      glyph: "\u{F0741}", keys: "touchscreen touch screen pen stylus tablet mode rotate rotation on-screen keyboard osk squeekboard swipe 2-in-1" },
        { id: "keybinds",      name: "Keyboard Shortcuts",  glyph: "\u{F0313}", keys: "keys binds hotkeys shortcuts screenshot print capture record" },
        { id: "sound",         name: "Sound",               glyph: "\u{F057E}", keys: "volume output input microphone speakers audio mute headphones" },
        { id: "network",       name: "Wi-Fi & Network",     glyph: "\u{F05A9}", keys: "wifi ethernet internet password share" },
        { id: "vpn",           name: "VPN & Connection",    glyph: "\u{F0582}", keys: "vpn wireguard openvpn dns ip address static fixed router hotspot tethering share internet data usage wired ethernet" },
        { id: "bluetooth",     name: "Bluetooth",           glyph: "\u{F00AF}", keys: "devices headphones pair" },
        { id: "phone",         name: "Phone",               glyph: "\u{F011C}", keys: "phone kde connect kdeconnect android iphone mobile pair battery ring find send file clipboard notifications remote media" },
        { id: "power",         name: "Battery & Power",     glyph: "\u{F0079}", keys: "battery charge limit power profile performance warning laptop energy saver" },
        { id: "powermenu",     name: "Power Menu",          glyph: "\u{F0425}", keys: "power menu shut down shutdown restart reboot log out logout sleep suspend hibernate lock layout design style horizon tiles column buttons confirm uptime" },
        { id: "idle",          name: "Lock & Sleep",        glyph: "\u{F04B2}", keys: "idle timeout screen off suspend lock after sleep hibernate screen saver dim" },
        { id: "asus",          name: "ASUS Hardware",       glyph: "\u{F061A}", keys: "fan curve keyboard light" },
        { id: "installed",     name: "Installed Apps",      glyph: "\u{F003B}", keys: "uninstall remove packages" },
        { id: "apps",          name: "Default Apps",        glyph: "\u{F003B}", keys: "browser mail terminal file manager task manager open with default" },
        { id: "startup",       name: "Startup Apps",        glyph: "\u{F040A}", keys: "autostart login start on login" },
        { id: "language",      name: "Language & Region",   glyph: "\u{F05CA}", keys: "locale formats date numbers region" },
        { id: "privacy",       name: "Privacy",             glyph: "\u{F0483}", keys: "camera microphone screen recording sharing history clear recent files online location mute" },
        { id: "accessibility", name: "Accessibility",       glyph: "\u{F0A19}", keys: "large text bigger contrast colour blind color filter greyscale invert zoom magnifier motion reduce pointer cursor size on-screen keyboard vision" },
        { id: "storage",       name: "Storage",             glyph: "\u{F02CA}", keys: "disk space free full clean cleanup trash cache packages logs flatpak snapshots drive" },
        { id: "datetime",      name: "Date & Time",         glyph: "\u{F0954}", keys: "clock timezone time zone automatic internet ntp 24 hour set date" },
        { id: "account",       name: "Your Account",        glyph: "\u{F0004}", keys: "user name picture photo avatar face password login profile" },
        { id: "about",         name: "About",               glyph: "\u{F02FD}", keys: "system version hardware computer name processor memory storage kernel modules gaming ai ollama docker nvidia hibernate login" },
        { id: "updates",       name: "Updates & Backups",   glyph: "\u{F06B0}", keys: "update upgrade packages channel stable dev develop beta doctor reinstall repo backup restore point export import" },
    ]
    // search: pages whose name, group or words match every word typed, then single settings (a row's label,
    // hint or group title) so "blink" finds Terminal > Cursor > Blink; picking a setting scrolls to it and flashes it
    property string query: ""
    readonly property var queryWords: query.trim().toLowerCase().split(/\s+/).filter(w => w)
    readonly property var results: {
        const words = queryWords
        if (!words.length) return []
        const visible = [].concat(...sections.map(g => g.pages.map(p => ({ page: p, group: g.name }))))   // no flatMap in this JS engine
        return visible.map(v => Object.assign({ group: v.group }, allSections.find(x => x.id === v.page)))
            .filter(p => p.id && words.every(w => (p.name + " " + p.group + " " + p.keys + " " + Tr.t(p.name)).toLowerCase().includes(w)))
            .sort((a, b) => words.every(w => b.name.toLowerCase().includes(w)) - words.every(w => a.name.toLowerCase().includes(w)))   // a page's own name first
    }
    readonly property var rowResults: {
        const words = queryWords
        if (!words.length) return []
        const shown = [].concat(...sections.map(g => g.pages))
        const hit = (r, text) => words.every(w => text.toLowerCase().includes(w))
        const found = rowIndex.filter(r => shown.includes(r.page) && hit(r, r.label + " " + r.hint + " " + r.group + " " + Tr.t(r.label)))
        // labels that match beat hints that match
        found.sort((a, b) => hit(b, b.label) - hit(a, a.label))
        return found.slice(0, 12)
    }
    function openResult(r) {   // a page result, or a row result ({ page, label, group })
        if (r.label === undefined) { show(r.id); return }
        show(r.page)
        pendingRow = r
        jump.restart()
    }

    // every row's label and hint, and the title of the group it is in, read once from the page files
    property var rowIndex: []
    property var pendingRow: null
    signal editWidget(string id)   // a setting found in a widget's popup: the Widgets page opens it
    signal editBarItem(string id)  // the same for a bar item's ("clock"), on the Menu Bar page
    Process {
        running: root.open && root.rowIndex.length === 0
        workingDirectory: Quickshell.shellDir
        command: ["sh", "-c", "grep -nE '(label|hint|title|visible: (page.widget|g.kind) ===):? \"' SettingsPage*.qml WidgetOptions.qml SettingsBar*.qml"]
        stdout: StdioCollector { onStreamFinished: root.rowIndex = root.parseRows(text) }
    }
    function parseRows(text) {
        const rows = [], group = {}, field = /(label|hint|title): "((?:[^"\\]|\\.)*)"/g
        let last = null, widget = "", bar = "", barLine = 0
        for (const line of text.split("\n")) {
            const m = /^(?:SettingsPage)?(\w+)\.qml:(\d+):(.*)$/.exec(line)
            if (!m) continue
            const file = m[1].charAt(0).toLowerCase() + m[1].slice(1)   // DisplaysPresets is part of Displays
            if (file === "home") continue   // its rows are doors to other pages
            // a bar item's popup: a row belongs to the item named beside it or on the line before; the ones every item shares are left out
            const popup = /^settingsBar(Item|Clock|Sysinfo)$/.exec(file)?.[1] ?? ""
            const only = popup === "Item" && !m[3].includes("item: g") ? /visible: g\.kind === "([\w-]+)"/.exec(m[3]) : null
            if (only) { bar = only[1]; barLine = Number(m[2]) }
            const item = popup === "Clock" ? "clock" : popup === "Sysinfo" ? "sysinfo" : popup && Number(m[2]) - barLine <= 1 ? bar : ""
            if (popup) group.bar = BarItems.info(item).name
            const page = (allSections.find(p => p.id === file) ?? allSections.find(p => file.startsWith(p.id)) ?? (file === "widgetOptions" ? pageOf("widgets") : file.startsWith("settingsBar") ? pageOf("bar") : null))?.id
            if (!page) continue
            const n = Number(m[2])
            const w = file === "widgetOptions" ? /visible: page\.widget === "(\w+)"/.exec(m[3]) : null   // a widget's popup: its rows are listed under its name
            if (file !== "widgetOptions") widget = ""
            if (w) { widget = w[1]; group[page] = Widgets.all[widget]?.name ?? "" }
            let f
            field.lastIndex = 0
            while ((f = field.exec(m[3])) !== null) {
                const value = f[2].replace(/\\"/g, '"')
                if (f[1] === "title") { if (!widget && !popup) group[page] = value }
                else if (popup && !item) last = null
                // a label that is a glyph or the first half of a name ("On " + screen) is no use in the list
                else if (f[1] === "label" && !/^$|^\\u|\s$/.test(value)) { last = { page, label: value, hint: "", group: group[page] ?? "", line: n, widget, item }; rows.push(last) }
                else if (last && last.page === page && n - last.line <= 2 && !last.hint) last.hint = value
            }
        }
        return rows
    }
    // after a row result opens its page: once laid out, scroll the row into view and flash it
    Timer { id: jump; interval: 60; onTriggered: if (root.pendingRow) { const r = root.pendingRow; root.pendingRow = null; if (r.widget) root.editWidget(r.widget); else if (r.item) root.editBarItem(r.item); else root.scrollToRow(r) } }

    // s: a group id (its first page), a page id, or "" (where you left off)
    function show(s) {
        const to = moved[s], id = to ? to[0] : s
        const g = sections.find(x => x.id === id) ?? sections.find(x => x.pages.includes(id))
        if (g) goTo(g.pages.includes(id) ? id : g.pages[0])
        open = true
        if (g && to && to[1]) landOn(to[1])
    }
    property string pendingGroup: ""
    function landOn(title) { pendingGroup = title; land.restart() }   // after show(): scroll to the group with this title
    Timer { id: land; interval: 60; onTriggered: root.scrollPage(root.pendingGroup) }

    // ---- where you have been: Alt+Left / Alt+Right, the mouse's side buttons, the arrows by the title
    property var past: []
    property var future: []
    function goTo(id) {
        if (id === pageId) return
        past = past.concat([pageId]).slice(-50)
        future = []
        place(id)
    }
    function place(id) {   // the page and the group it is in
        const g = sections.find(x => x.pages.includes(id))
        if (g) { section = g.id; pageId = id }
    }
    function back() { if (!past.length) return; const p = past[past.length - 1]; future = [pageId].concat(future); past = past.slice(0, -1); place(p) }
    function forward() { if (!future.length) return; const p = future[0]; past = past.concat([pageId]); future = future.slice(1); place(p) }

    // ---- options as "section.key"; "theme.key" is an adjustment of the active theme (Themes.adjust)
    function split(o) { const i = o.indexOf("."); return [o.slice(0, i), o.slice(i + 1)] }
    function optionChanged(o) {
        const [s, k] = split(o)
        return s === "theme" ? Config.appearance.custom?.[Config.appearance.theme]?.[k] !== undefined : Config.changed(s, k)
    }
    function resetOptions(list) {
        for (const o of list) { const [s, k] = split(o); if (s === "theme") Themes.adjust(k, undefined); else Config.reset(s, [k]) }
    }
    function resetPage(sections, keys, adjustments) {
        note = "This page is back to its defaults"
        for (const s of sections) Config.reset(s, keys)
        for (const k of adjustments ?? []) Themes.adjust(k, undefined)
        note = ""
    }

    // ---- undo: every change you make here, newest last. Changes in one go (a slider being dragged, a page's reset)
    // are one step. Saved state and the screens' layout (Displays has its own Revert) are left out.
    property var undos: []      // { changes: [{ section, key, old }], text, at }
    property string note: ""    // what to call the changes being made now
    property bool undoing: false
    readonly property var notUndone: ["launcher.usage", "launcher.recent", "focus.restore", "system.recentSettings", "system.welcomed", "displays.layout",
                                      "caffeine.on", "caffeine.minutes", "caffeine.endsAt", "idle.imported", "input.imported", "displays.imported", "monitorShare.imported"]
    Connections {
        target: Config
        function onEdited(section, key, old) { if (root.open && win.focused && !root.undoing && !root.notUndone.includes(section + "." + key)) root.record(section, key, old) }
    }
    function record(section, key, old) {
        const now = Date.now(), last = undos[undos.length - 1], had = last?.changes.some(c => c.section === section && c.key === key) ?? false
        if (last && now - last.at < (had ? 1200 : 250)) {   // still the same go: the first old value is the one to go back to
            if (!had) last.changes.push({ section: section, key: key, old: old })
            last.at = now
            undoBar.show(last.text)
            return
        }
        const row = findOnPage(item => item.options !== undefined && item.saves !== undefined && item.options.includes(optionId(section, key, old)))
        const text = note !== "" ? note : row ? row.label + " changed" : "Setting changed"
        undos = undos.concat([{ changes: [{ section: section, key: key, old: old }], text: text, at: now }]).slice(-50)
        undoBar.show(text)
        if (row && note === "" && pageId !== "home") {
            const entry = pageId + "|" + row.label
            Config.set("system", "recentSettings", [entry].concat(Array.from(Config.system.recentSettings).filter(e => e !== entry)).slice(0, 6))
        }
    }
    function optionId(section, key, old) {   // an adjustment is saved in one object: which part of it changed?
        if (section !== "appearance" || key !== "custom") return section + "." + key
        const t = Config.appearance.theme, a = old?.[t] ?? {}, b = Config.appearance.custom?.[t] ?? {}
        return "theme." + (Object.keys(Object.assign({}, a, b)).find(k => JSON.stringify(a[k]) !== JSON.stringify(b[k])) ?? "")
    }
    function undo() {
        const last = undos[undos.length - 1]
        if (!last) return
        undoing = true
        for (const c of last.changes) Config.set(c.section, c.key, c.old)
        undoing = false
        undos = undos.slice(0, -1)
        undoBar.hide()
    }

    GlobalShortcut { appid: "hyprism"; name: "settings"; description: "Settings"; onPressed: root.open = !root.open }
    IpcHandler {
        target: "settings"
        function open(section: string): void { root.show(section) }
        function toggle(): void { root.open = !root.open }
        function close(): void { root.open = false }
        function back(): void { root.back() }
        function forward(): void { root.forward() }
        function undo(): void { root.undo() }
        // scroll the page: "top", "bottom", "+600"/"-600" (pixels), or a group's title ("Advanced")
        function scroll(where: string): string { return root.scrollPage(where) }
        // open Settings with this in the search field: `qs ipc call settings search blink`
        function search(text: string): void { root.open = true; win.startSearch(); searchField.text = text }
    }
    readonly property real scrolled: page.contentY       // for a page that keeps something in view
    readonly property real pageHeight: page.height
    function scrollPage(where) {
        const max = Math.max(0, page.contentHeight - page.height)
        let y = where === "top" ? 0 : where === "bottom" ? max : /^[+-]\d+$/.test(where) ? page.contentY + Number(where) : -1
        if (y < 0) {   // a group by its title: the first SettingGroup on the page with that title (any case)
            const g = findOnPage(item => item.rows !== undefined && String(item.title).toLowerCase() === where.toLowerCase())
            if (!g) return "no group \"" + where + "\" on " + root.pageId
            y = g.mapToItem(page.contentItem, 0, 0).y - Theme.spaceS
        }
        page.contentY = Math.max(0, Math.min(y, max))
        return "scrolled to " + Math.round(page.contentY) + " of " + Math.round(max)
    }
    // the first item on the page that passes test(item, title of the SettingGroup it is in)
    function findOnPage(test) {
        const find = (item, group) => {
            if (test(item, group)) return item
            const g = item.rows !== undefined && item.title !== undefined ? String(item.title) : group
            for (const c of item.children) { const f = find(c, g); if (f) return f }
            return null
        }
        return pageLoader.item ? find(pageLoader.item, "") : null
    }
    function scrollToRow(r) {
        const isRow = (item, g) => item.stacked !== undefined && item.visible && item.label === r.label
        const row = findOnPage((item, g) => isRow(item) && (!r.group || g === r.group)) ?? findOnPage(isRow)
        if (!row) { if (r.group) scrollPage(r.group); return }   // hidden until another option is on, or in a popup: its group
        const max = Math.max(0, page.contentHeight - page.height)
        page.contentY = Math.max(0, Math.min(row.mapToItem(page.contentItem, 0, 0).y - page.height / 3, max))
        row.flash()
    }

    // Lua table literal from a plain JS object (strings, numbers, booleans, nested objects)
    function lua(value, indent) {
        indent = indent || ""
        // JSON's \u00XX (control characters) isn't Lua; \xXX is
        if (typeof value === "string") return JSON.stringify(value).replace(/\\\\|\\u00([0-9a-fA-F]{2})/g, (m, h) => h ? "\\x" + h : m)
        if (value === null || value === undefined) return "nil"
        if (typeof value === "number" || typeof value === "boolean") return String(value)
        const inner = indent + "    "
        return "{\n" + Object.keys(value).map(k =>
            inner + "[" + JSON.stringify(k) + "] = " + lua(value[k], inner) + ",").join("\n") + "\n" + indent + "}"
    }

    // Write a text file under ~/.config (Hyprland's settings/ by default). The path and the text go in as
    // arguments, never as part of the script, so nothing in them can run as shell. mkdir: settings/ isn't
    // in git (your own choices), so a fresh install has to create it. Written to a temp file, then moved,
    // so a reader never sees half a file. then: a command line (argv) run after the write.
    function writeConfigFile(rel, text, then) {
        Quickshell.execDetached(["sh", "-c", 'f="$HOME/.config/$1"; mkdir -p "$(dirname "$f")" && printf "%s\\n" "$2" > "$f.tmp" && mv -f "$f.tmp" "$f" && shift 2 && [ $# -gt 0 ] && exec "$@"; true',
                                 "sh", rel, text].concat(then ?? []))
    }
    function writeHyprFile(rel, text) { writeConfigFile("hypr/" + rel, text) }

    FloatingWindow {
        id: win
        // Narrow window: the sidebar shrinks to icons and the page margins tighten; rows put their
        // control under the label when both don't fit (SettingRow). Anything still too big scrolls.
        readonly property bool compact: width < 780
        readonly property int pad: width < 640 ? Theme.spaceL : 28
        // filling (almost) the whole screen means Hyprland has it maximised
        readonly property bool maximised: screen ? width >= screen.width - 80 && height >= screen.height - 120 : false
        // a narrow window shows the search field only while searching (Ctrl+F, or the search button)
        property bool searching: false
        readonly property bool slim: compact && !searching   // the sidebar shows icons only
        function startSearch() { searching = true; searchField.forceActiveFocus() }
        function pick(r) { root.openResult(r); searchField.text = ""; searching = false }

        readonly property bool focused: glass.Window.active
        visible: root.open
        title: "Settings"
        color: "transparent"
        implicitWidth: 1020
        implicitHeight: 760
        minimumSize: Qt.size(460, 360)
        onVisibleChanged: if (!visible) root.open = false

        Glass {
            id: glass
            anchors.fill: parent
            strong: true
            radius: 0
            border.width: 0

            // ---- sidebar ---------------------------------------------------------------------
            Rectangle {
                id: sidebar
                enabled: !root.sheetOpen
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                width: win.slim ? 64 : 240
                color: Theme.sidebar
                MoreBelow { z: 1; flick: nav; ground: Qt.tint(Theme.glassStrong, Theme.sidebar); anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }

                Flickable {
                    id: nav
                    anchors.fill: parent
                    contentHeight: navColumn.implicitHeight + 30
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    QQC.ScrollBar.vertical: GlassScrollBar {}
                    function reveal(item) {   // the page you're on, when its line is outside the view
                        if (!item?.current) return
                        const y = item.mapToItem(contentItem, 0, 0).y, room = 24
                        contentY = Math.max(0, Math.min(contentHeight - height, Math.max(y + item.height + room - height, Math.min(contentY, y - room))))
                    }

                    Column {
                        id: navColumn
                        x: 12; y: 18
                        width: sidebar.width - 24
                        spacing: 2

                        Text {
                            visible: !win.slim
                            text: "Settings"
                            leftPadding: 10
                            bottomPadding: 12
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.fontHeading; weight: Font.Bold }
                        }
                        Rectangle {   // narrow window: a search button in place of the field
                            visible: win.slim
                            width: parent.width
                            height: Math.max(34, Theme.hit)
                            radius: Theme.radiusSmall
                            color: findArea.containsMouse ? Theme.fillHover : "transparent"
                            activeFocusOnTab: true
                            Keys.onReturnPressed: win.startSearch()
                            Keys.onSpacePressed: win.startSearch()
                            FocusRing {}
                            Text { anchors.centerIn: parent; text: "\u{F0349}"; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
                            MouseArea { id: findArea; Accessible.role: Accessible.Button; Accessible.name: "Search settings"; Accessible.onPressAction: win.startSearch()
                                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.startSearch() }
                            ToolTipText { shown: findArea.containsMouse; text: "Search settings (Ctrl+F)" }
                        }
                        TextField {   // search: type to list matching pages and settings, Enter opens the first
                            id: searchField
                            visible: !win.slim
                            width: parent.width
                            placeholder: "Search settings"
                            accessibleName: "Search settings"
                            onTextChanged: root.query = text
                            onAccepted: { const r = root.results[0] ?? root.rowResults[0]; if (r) win.pick(r) }
                            Keys.onEscapePressed: { if (text !== "") text = ""; else win.searching = false }
                            Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()   // into the results or the sidebar
                        }
                        Item { width: 1; height: 8; visible: searchField.visible }
                        Column {   // nothing found: say so, and what does work
                            visible: root.queryWords.length > 0 && root.results.length === 0 && root.rowResults.length === 0
                            width: parent.width
                            leftPadding: 10; topPadding: 6; spacing: 4
                            Text { width: parent.width - 10; wrapMode: Text.Wrap; text: "Nothing matches \u201C" + root.query.trim() + "\u201D"; color: Theme.text
                                   font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium } }
                            Text { width: parent.width - 10; wrapMode: Text.Wrap; text: "Try one word, like volume, dark or blink"; color: Theme.subtext
                                   font { family: Theme.font; pixelSize: Theme.fontCaption } }
                        }
                        Repeater {   // search results replace the groups while there is a query: pages first
                            model: root.results
                            SettingsSearchResult { required property var modelData; glyph: modelData.glyph; title: Tr.t(modelData.name); place: Tr.t(modelData.group); onChosen: win.pick(modelData) }
                        }
                        Text {
                            visible: root.rowResults.length > 0
                            leftPadding: 10; topPadding: root.results.length ? 10 : 2; bottomPadding: 2
                            text: "Settings"
                            color: Theme.subtext
                            font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.DemiBold }
                        }
                        Repeater {   // then single settings
                            model: root.rowResults
                            SettingsSearchResult { required property var modelData; onChosen: win.pick(modelData); glyph: root.allSections.find(p => p.id === modelData.page)?.glyph ?? ""; title: Tr.t(modelData.label)
                                           place: root.pageTitle(modelData.page) + (modelData.group ? " \u203A " + Tr.t(modelData.group) : "") }
                        }

                        Repeater {
                            model: root.query.trim() === "" ? root.sections : []
                            Column {
                                id: navGroup
                                required property var modelData
                                readonly property bool current: root.section === modelData.id
                                readonly property bool open: current && modelData.pages.length > 1 && !win.slim
                                width: parent.width
                                spacing: 2
                                Rectangle {
                                    width: parent.width
                                    height: Math.max(34, Theme.hit)
                                    radius: Theme.radiusSmall
                                    // keyboard: Tab to the sidebar, Up / Down through it, Enter opens
                                    activeFocusOnTab: true
                                    Keys.onReturnPressed: root.show(modelData.id)
                                    Keys.onSpacePressed: root.show(modelData.id)
                                    Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
                                    Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
                                    FocusRing {}
                                    // one mark per place: a group with its pages open shows them instead of a plate
                                    readonly property bool plate: current && !navGroup.open
                                    color: plate ? Theme.fillActive : navArea.containsMouse ? Theme.fillHover : "transparent"
                                    border { color: plate ? Theme.stroke : "transparent"; width: 1 }
                                    Row {
                                        anchors { left: parent.left; leftMargin: win.slim ? (parent.width - 24) / 2 : 10; verticalCenter: parent.verticalCenter }
                                        spacing: 10
                                        Rectangle {
                                            width: 24; height: 24; radius: Math.min(7, Theme.radiusSmall)
                                            color: current ? Theme.accent : Theme.fill
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.glyph
                                                color: current ? Theme.accentText : Theme.text
                                                font { family: Theme.iconFont; pixelSize: Theme.iconSmall - 2 }
                                            }
                                            Rectangle {   // Hyprism has updates (Settings > Updates & Backups says which)
                                                visible: modelData.id === "system" && Updates.count > 0
                                                anchors { right: parent.right; top: parent.top; margins: -3 }
                                                width: 9; height: 9; radius: 4.5
                                                color: Theme.accent
                                                border { color: Theme.base; width: 1.5 }
                                            }
                                        }
                                        Text {
                                            visible: !win.slim
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: sidebar.width - 24 - 54
                                            elide: Text.ElideRight
                                            text: Tr.t(modelData.name)
                                            color: Theme.text
                                            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: current ? Font.DemiBold : Font.Normal }
                                        }
                                    }
                                    MouseArea { id: navArea; Accessible.role: Accessible.Button; Accessible.name: Tr.t(modelData.name); Accessible.onPressAction: root.show(modelData.id); anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.show(modelData.id) }
                                }
                                // submenu: the open group's pages
                                Repeater {
                                    model: navGroup.open ? navGroup.modelData.pages : []
                                    Rectangle {
                                        required property string modelData
                                        readonly property bool current: root.pageId === modelData
                                        onCurrentChanged: if (current) Qt.callLater(nav.reveal, this)
                                        Component.onCompleted: if (current) Qt.callLater(nav.reveal, this)
                                        width: parent.width
                                        height: Math.max(30, Theme.hit)
                                        radius: Theme.radiusSmall
                                        activeFocusOnTab: true
                                        Keys.onReturnPressed: root.show(modelData)
                                        Keys.onSpacePressed: root.show(modelData)
                                        Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
                                        Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
                                        FocusRing {}
                                        color: subArea.containsMouse && !current ? Theme.fillHover : "transparent"
                                        Rectangle {   // a short accent bar beside the page you're on
                                            visible: parent.current
                                            anchors { left: parent.left; leftMargin: 26; verticalCenter: parent.verticalCenter }
                                            width: 3; height: 14; radius: 1.5
                                            color: Theme.accent
                                        }
                                        Text {
                                            anchors { left: parent.left; leftMargin: 44; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                            text: root.pageTitle(modelData)
                                            elide: Text.ElideRight
                                            color: parent.current ? Theme.text : Theme.subtext
                                            font { family: Theme.font; pixelSize: Theme.fontLabel; weight: parent.current ? Font.DemiBold : Font.Normal }
                                        }
                                        MouseArea { id: subArea; Accessible.role: Accessible.Button; Accessible.name: modelData; Accessible.onPressAction: root.show(modelData); anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.show(modelData) }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle { // divider
                anchors { left: sidebar.right; top: parent.top; bottom: parent.bottom }
                width: 1
                color: Theme.stroke
            }

            // ---- the page's own bar: stays put while the page scrolls under it, so no row ends up behind the window buttons ----
            RowLayout {   // back and forward, then the page's title; the sidebar already shows its group
                id: header
                anchors { left: page.left; leftMargin: win.pad; right: page.right; rightMargin: 112; top: parent.top; topMargin: Theme.spaceL }   // clear of the window buttons
                height: 28
                spacing: Theme.spaceXs
                Repeater {
                    model: [{ glyph: "\u{F0141}", tip: "Back (Alt+Left)", on: root.past.length > 0, go: () => root.back() },
                            { glyph: "\u{F0142}", tip: "Forward (Alt+Right)", on: root.future.length > 0, go: () => root.forward() }]
                    Rectangle {
                        required property var modelData
                        visible: root.past.length > 0 || root.future.length > 0
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28
                        radius: Theme.radiusSmall
                        enabled: modelData.on
                        color: goArea.containsMouse ? Theme.fillHover : "transparent"
                        activeFocusOnTab: enabled
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.tip
                        Accessible.onPressAction: modelData.go()
                        Keys.onReturnPressed: modelData.go()
                        Keys.onSpacePressed: modelData.go()
                        FocusRing {}
                        Text { anchors.centerIn: parent; text: modelData.glyph; color: parent.enabled ? Theme.text : Theme.muted; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
                        MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.go() }
                        ToolTipText { shown: goArea.containsMouse; text: modelData.tip }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: root.pageTitle(root.pageId)
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.displayFont; pixelSize: Theme.fontHeading + 1; weight: Theme.displayWeight > Font.Medium ? Theme.displayWeight : Font.Bold }
                }
            }
            Rectangle {   // where the page goes under it, once it is scrolled
                anchors { left: page.left; right: page.right; bottom: page.top }
                height: 1
                color: Theme.stroke
                opacity: page.contentY > 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
            }

            // ---- page ------------------------------------------------------------------------
            Flickable {
                id: page
                enabled: !root.sheetOpen
                anchors { left: sidebar.right; leftMargin: 1; right: parent.right; top: header.bottom; topMargin: Theme.spaceM; bottom: parent.bottom }
                contentHeight: pageColumn.implicitHeight + pageColumn.y + Theme.spaceL
                contentWidth: pageColumn.width + win.pad * 2     // wider than the window only below ~340 px of page
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                QQC.ScrollBar.vertical: GlassScrollBar {}
                QQC.ScrollBar.horizontal: GlassScrollBar {}

                Connections { target: root; function onPageIdChanged() { page.contentY = 0; page.contentX = 0 } }
                // Page Up / Page Down scroll the page wherever the keyboard focus is (the Flickable has no keys of its own)
                Shortcut { sequence: "PgDown"; context: Qt.WindowShortcut; onActivated: root.scrollPage("+" + Math.round(page.height * 0.85)) }
                Shortcut { sequence: "Ctrl+F"; context: Qt.WindowShortcut; onActivated: win.startSearch() }
                Shortcut { sequence: "Alt+Left"; context: Qt.WindowShortcut; onActivated: root.back() }
                Shortcut { sequence: "Alt+Right"; context: Qt.WindowShortcut; onActivated: root.forward() }
                Shortcut { sequence: "Ctrl+Z"; context: Qt.WindowShortcut; enabled: !root.sheetOpen; onActivated: root.undo() }
                Shortcut { sequence: "PgUp"; context: Qt.WindowShortcut; onActivated: root.scrollPage("-" + Math.round(page.height * 0.85)) }

                ColumnLayout {
                    id: pageColumn
                    x: win.pad; y: Theme.spaceXs
                    width: Math.max(page.width - win.pad * 2, 340)
                    spacing: 16

                    // narrow window: the sidebar shows icons only, so the group's pages become tabs
                    // (they wrap: one long row made every page wider than the window)
                    Flow {
                        visible: win.compact && root.currentGroup.pages.length > 1
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs
                        Repeater {
                            model: root.currentGroup.pages
                            Chip {
                                required property string modelData
                                label: root.pageName(modelData)
                                active: modelData === root.pageId
                                onClicked: root.show(modelData)
                            }
                        }
                    }

                    Loader {
                        id: pageLoader
                        Layout.fillWidth: true
                        property bool built: false   // opened once: the page stays loaded across close / open
                        active: root.open || built
                        Connections { target: root; function onOpenChanged() { if (root.open) pageLoader.built = true } }
                        source: "SettingsPage" + root.pageId.charAt(0).toUpperCase() + root.pageId.slice(1) + ".qml"
                        // a new page fades in and rises a few pixels, so the swap reads as a change, not a flash
                        onLoaded: pageIn.restart()
                        transform: Translate { id: pageShift }
                        ParallelAnimation {
                            id: pageIn
                            NumberAnimation { target: pageLoader; property: "opacity"; from: 0; to: 1; duration: Theme.anim; easing.type: Theme.easing }
                            NumberAnimation { target: pageShift; property: "y"; from: Theme.moves ? 10 : 0; to: 0; duration: Theme.anim; easing.type: Theme.easing }
                        }
                    }
                }
            }
            MoreBelow { flick: page; anchors { left: page.left; right: page.right; bottom: page.bottom; rightMargin: 12 } }   // never a row cut in half

            MouseArea {   // the mouse's back and forward buttons, anywhere in the window
                anchors.fill: parent
                enabled: !root.sheetOpen
                acceptedButtons: Qt.BackButton | Qt.ForwardButton
                onClicked: m => m.button === Qt.BackButton ? root.back() : root.forward()
            }

            Rectangle {   // what just changed, and a way back
                id: undoBar
                property string text
                property bool shown: false
                function show(t) { text = t; shown = true; away.restart() }
                function hide() { shown = false }
                anchors { horizontalCenter: page.horizontalCenter; bottom: page.bottom; bottomMargin: shown ? 20 : 8 }
                width: undoRow.implicitWidth + 12 + 18
                height: Math.max(42, Theme.hit + 8)
                radius: Theme.radius === 0 ? 0 : height / 2
                color: Theme.raised
                border { color: Theme.strokeStrong; width: 1 }
                opacity: shown ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                Behavior on anchors.bottomMargin { enabled: Theme.moves; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
                Timer { id: away; interval: 6000; running: undoBar.shown && !undoOver.hovered; onTriggered: undoBar.hide() }
                HoverHandler { id: undoOver }
                Row {
                    id: undoRow
                    anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                    spacing: 14
                    Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, page.width - 160); elide: Text.ElideRight; text: undoBar.text; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel } }
                    PillButton { text: "Undo"; enabled: undoBar.shown; onClicked: root.undo(); ToolTipText { shown: undoOver.hovered; text: "Ctrl+Z" } }
                }
            }

            Item { id: sheetLayer; anchors.fill: parent; Component.onCompleted: root.sheetHost = sheetLayer }   // SettingsSheet cards

            // ---- window buttons: minimise, maximise, close (the shell draws its own, like a GTK app) ----
            Row {
                anchors { top: parent.top; right: parent.right; margins: 12 }
                spacing: 8
                Repeater {
                    model: [
                        { glyph: "\u{F05B0}", tip: "Minimise", act: () => Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.move({ workspace = \"special:minimized\", follow = false })"]) },
                        { glyph: win.maximised ? "\u{F05B2}" : "\u{F05AF}", tip: win.maximised ? "Restore" : "Maximise", act: () => Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.fullscreen({ action = \"toggle\", mode = \"maximized\" })"]) },
                        { glyph: "\u{F05AD}", tip: "Close", act: () => root.open = false }
                    ]
                    Rectangle {
                        required property var modelData
                        width: 24; height: 24; radius: Theme.radiusSmall
                        color: btnArea.pressed ? Theme.fillActive : btnArea.containsMouse ? Theme.fillHover : Theme.fill
                        border { color: Theme.stroke; width: 1 }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.glyph
                            color: Theme.text
                            font { family: Theme.iconFont; pixelSize: Theme.glyphS }
                        }
                        MouseArea { id: btnArea; Accessible.role: Accessible.Button; Accessible.name: modelData.tip; Accessible.onPressAction: modelData.act(); anchors.fill: parent; hoverEnabled: true; onClicked: modelData.act() }
                        ToolTipText { shown: btnArea.containsMouse; text: modelData.tip }
                    }
                }
            }
        }
    }
}
