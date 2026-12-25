import Quickshell
import QtQuick
import QtQuick.Layouts

// Control Center: the panel itself, drawn here at its real size, is the editor. Click a piece and its options show beside
// it; drag it to move it (ControlCenterPiece lies over each one and calls `choose`, `placed`, `nudge` and `remove` here).
// Beside it: what is picked, what can be added, and the look. Saved in Config.controlCenter (sections / tiles / sliders /
// toggles orders, folded, shortcuts and a hidden list).
ColumnLayout {
    id: page
    spacing: 20

    readonly property var hidden: Array.from(Config.controlCenter.hidden)
    readonly property bool wide: width >= 640
    readonly property bool cards: ControlCenter.cards
    readonly property PanelState preview: PanelState { editor: page }   // the drawn panel's own state: nothing in it opens
    readonly property Item floatOn: parent   // a dragged piece floats above the whole page
    property string refocus                  // "kind:id": the piece that takes the focus when it is made again

    // ---- what is picked ----
    property var pick: null                  // { kind, id }, see ControlCenterPiece
    readonly property bool tile: pick?.kind === "cc-tile"
    readonly property bool large: tile && ControlCenter.split.tiles.includes(pick.id)
    readonly property bool sound: pick !== null && (pick.kind === "cc-part" ? pick.id === "sound" : pick.kind === "cc-row" && pick.id === "audio")
    readonly property var picked: {
        if (!pick) return { label: "", glyph: "", about: "" }
        if (pick.kind === "cc-head") return { label: "Battery and temperature", glyph: "\u{F0079}", about: "The top line. Settings, Lock and Power always stay beside it." }
        if (pick.kind === "cc-shortcut") return CcShortcuts.list[pick.id] ? Object.assign({ about: "A button at the bottom of the panel" }, CcShortcuts.describe(CcShortcuts.list[pick.id])) : { label: "", glyph: "", about: "" }
        const inf = ControlCenter.info(pick.id)
        return { label: inf.label, glyph: inf.glyph, about: inf.about ?? inf.hint ?? "" }
    }
    readonly property var peers: !pick ? [] : pick.kind === "cc-tile" ? (large ? ControlCenter.split.tiles : ControlCenter.split.toggles) : pick.kind === "cc-part" ? ControlCenter.blockParts
                               : pick.kind === "cc-row" ? ControlCenter.allRows.filter(r => ControlCenter.rowShown(r, true)) : pick.kind === "cc-shortcut" ? CcShortcuts.list.map((x, i) => i) : []
    readonly property int place: pick ? peers.indexOf(pick.id) : -1
    readonly property bool removable: pick !== null && pick.kind !== "cc-head" && pick.id !== "block"
    function choose(kind, id) {
        pick = pick?.kind === kind && pick?.id === id ? null : { kind: kind, id: id }
        if (pick && wide && flick) Qt.callLater(() => flick.contentY = 0)   // its options are at the top
    }

    // ---- moving: `id` goes right before or after `target` ----
    function write(key, value) { Config.set("controlCenter", key, value) }
    function moved(list, id, target, after) {
        const l = list.filter(x => x !== id), i = l.indexOf(target)
        l.splice(i < 0 ? l.length : i + (after ? 1 : 0), 0, id)
        return l
    }
    function saveRows(rows) {   // "block" back into its sections, in their own order
        const block = ControlCenter.order("sections").filter(x => ControlCenter.blockSections.includes(x))
        write("sections", rows.reduce((l, r) => l.concat(r === "block" ? block : [r]), []))
    }
    // both groups as they are drawn, then the ones that don't show
    function saveTiles(tiles, toggles) {
        if (cards) while (tiles.length > ControlCenter.blockMax) toggles = [tiles.pop()].concat(toggles)
        const rest = ControlCenter.order("tiles").concat(ControlCenter.order("toggles")).filter(x => !tiles.includes(x) && !toggles.includes(x))
        const rows = ControlCenter.unarranged ? ["connections"].concat(ControlCenter.order("sections").filter(x => x !== "connections")) : null
        write("tiles", tiles)
        write("toggles", toggles.concat(rest))
        if (rows) { write("sections", rows); setShown("connections", true) }
    }
    function settle() { if (ControlCenter.unarranged) saveTiles(ControlCenter.split.tiles.slice(), ControlCenter.split.toggles.slice()) }
    function placed(kind, id, target, after) {
        if (id === target) return
        settle()
        const s = ControlCenter.split
        if (kind === "cc-tile") {
            const t = s.tiles.filter(x => x !== id), r = s.toggles.filter(x => x !== id)
            if (t.includes(target)) saveTiles(moved(t, id, target, after), r)
            else saveTiles(t, moved(r, id, target, after))
        } else if (kind === "cc-row") saveRows(moved(ControlCenter.allRows, id, target, after))
        else if (kind === "cc-part") {
            const parts = moved(ControlCenter.blockParts, id, target, after)
            const secs = parts.map(p => p === "sound" || p === "mic" ? "audio" : p).filter((x, i, all) => all.indexOf(x) === i)
            const block = secs.concat(ControlCenter.blockSections.filter(x => !secs.includes(x)))
            write("sections", ControlCenter.allRows.reduce((l, r) => l.concat(r === "block" ? block : [r]), []))
            const bars = parts.filter(p => p === "sound" || p === "mic")
            if (bars.length > 1) write("sliders", bars)
        } else if (kind === "cc-shortcut") {
            const l = CcShortcuts.list.slice(), to = target + (after ? 1 : 0) - (id < target ? 1 : 0)
            l.splice(to, 0, l.splice(id, 1)[0])
            CcShortcuts.save(l)
            if (pick?.kind === kind) pick = { kind: kind, id: to }
        }
    }
    function placedIn(group, id) {   // dropped on the free room of the large or the round ones
        settle()
        const t = ControlCenter.split.tiles.filter(x => x !== id), r = ControlCenter.split.toggles.filter(x => x !== id)
        if (group === "tiles") {
            if (cards && t.length >= ControlCenter.blockMax) r.unshift(t.pop())   // full: the last one makes room
            saveTiles(t.concat([id]), r)
        } else saveTiles(t, r.concat([id]))
    }
    function nudge(kind, id, step) {
        const same = pick?.kind === kind && pick?.id === id
        const l = kind === "cc-tile" ? (ControlCenter.split.tiles.includes(id) ? ControlCenter.split.tiles : ControlCenter.split.toggles) : kind === "cc-part" ? ControlCenter.blockParts
                : kind === "cc-row" ? ControlCenter.allRows.filter(r => ControlCenter.rowShown(r, true)) : CcShortcuts.list.map((x, i) => i)
        const j = l.indexOf(id) + step
        if (j < 0 || j >= l.length) return
        if (!same || step === 0) refocus = kind + ":" + (kind === "cc-shortcut" ? j : id)
        placed(kind, id, l[j], step > 0)
    }

    // ---- showing and hiding ----
    function setShown(id, on) { write("hidden", on ? hidden.filter(x => x !== id) : hidden.filter(x => x !== id).concat([id])) }
    function setFolded(key, on) { const l = Array.from(Config.controlCenter.folded ?? []).filter(k => k !== key); write("folded", on ? l.concat([key]) : l) }
    readonly property bool micShown: cards ? ControlCenter.micBeside : ControlCenter.shownSliders.includes("mic")
    function setMic(on) {   // cards: beside the volume or behind its arrow; else on the Sound card or not
        if (cards) setFolded("sound", !on)
        if (on || !cards) setShown("mic", on)
    }
    function remove(kind, id) {
        if (kind === "cc-head" || id === "block") return
        settle()
        if (kind === "cc-shortcut") CcShortcuts.save(CcShortcuts.list.filter((x, i) => i !== id))
        else if (kind === "cc-part") { if (id === "mic") setMic(false); else setShown(id === "sound" ? "audio" : id, false) }
        else setShown(id, false)
        pick = null
    }
    // what is off the panel and could be on it (what this computer lacks is left out)
    readonly property var offRows: ["audio", "screen", "toggles", "media", "power"].concat(cards ? [] : ["connections"]).filter(x => hidden.includes(x) && (x !== "screen" || !cards || Sys.brightness >= 0))
    readonly property var offTiles: ControlCenter.order("tiles").concat(ControlCenter.order("toggles")).filter(x => hidden.includes(x) && ControlCenter.available(x))
    function add(id) {
        settle()
        const row = ["audio", "screen", "toggles", "media", "power", "connections"].includes(id)
        setShown(id, true)
        if (!row) {
            saveTiles(ControlCenter.split.tiles.filter(x => x !== id), ControlCenter.split.toggles.filter(x => x !== id).concat([id]))
            if (hidden.includes("toggles")) setShown("toggles", true)
        }
        pick = row ? (cards && (id === "audio" || id === "screen") ? { kind: "cc-part", id: id === "audio" ? "sound" : id } : { kind: "cc-row", id: id }) : { kind: "cc-tile", id: id }
    }
    function addName(id) { return cards && id === "screen" ? "Brightness" : cards && id === "audio" ? "Volume" : ControlCenter.info(id).label }

    // the page's scroll view, so the panel can stay in sight while you work down the options
    property Item flick: null
    // looked up again once the Loader has put the page in the scroll view (at completion it may not be there yet)
    function findFlick() { let p = parent; while (p && p.contentY === undefined) p = p.parent; flick = p }
    Component.onCompleted: { findFlick(); Qt.callLater(findFlick); ControlCenter.edited = true }
    Component.onDestruction: ControlCenter.edited = false
    onParentChanged: findFlick()

    // ---- the foot's shortcuts: the round buttons edit Config.controlCenter.shortcuts, one in a sheet at a time ----
    property int scEdit: -2                 // the one being edited: its index, -1 a new one, -2 none
    property var draft: ({ kind: "app", id: "" })
    property string query
    function setDraft(k, v) { const d = Object.assign({}, draft); d[k] = v; draft = d }
    function setKind(k) { draft = { kind: k, id: "" }; query = ""; search.text = "" }
    function openShortcut(i) {
        scEdit = i
        draft = i < 0 ? { kind: "app", id: "" } : JSON.parse(JSON.stringify(CcShortcuts.list[i]))
        query = ""; search.text = ""
        labelField.text = draft.label ?? ""; iconField.text = draft.icon ?? ""; commandField.text = draft.command ?? ""
        scSheet.show()
    }
    readonly property bool draftOk: draft.kind === "settings" || (draft.kind === "command" ? (draft.command ?? "").trim() !== "" : (draft.id ?? "") !== "")
    function saveShortcut() {
        if (!draftOk) return
        const d = { kind: draft.kind, id: draft.id ?? "" }
        if (draft.kind === "command") { d.id = ""; d.command = draft.command.trim(); if ((draft.label ?? "").trim()) d.label = draft.label.trim(); if ((draft.icon ?? "").trim()) d.icon = draft.icon.trim() }
        const l = CcShortcuts.list.slice()
        if (scEdit < 0) l.push(d); else l[scEdit] = d
        CcShortcuts.save(l)
        scSheet.close()
    }
    // what the picker lists for the chosen kind, matching the words typed (first few only)
    readonly property var matches: {
        const q = query.trim().toLowerCase(), k = draft.kind
        const all = k === "app" ? DesktopEntries.applications.values.filter(e => !e.noDisplay).map(e => ({ id: e.id, name: e.name, words: e.id, icon: e.icon, glyph: "" }))
            : k === "action" ? Actions.all.filter(a => Actions.available(a)).map(a => ({ id: a.id, name: a.name, words: a.words ?? "", icon: "", glyph: a.icon }))
            : k === "settings" ? SettingsApp.allSections.map(p => ({ id: p.id, name: p.name, words: p.keys ?? "", icon: "", glyph: p.glyph })).concat([{ id: "", name: "Settings (all)", words: "home", icon: "", glyph: "\u{F0493}" }])
            : []
        return all.filter(e => !q || (e.name + " " + e.words).toLowerCase().includes(q)).sort((a, b) => a.name.localeCompare(b.name)).slice(0, 6)
    }
    SettingsSheet {
        id: scSheet
        section: "controlCenter"; key: "shortcuts"
        title: page.scEdit === -1 ? "Add a shortcut" : "Edit shortcut"
        closeOnSave: false
        onSaved: page.saveShortcut()
        SettingRow {
            label: "Opens"
            Choice { options: CcShortcuts.kindNames; index: Math.max(0, CcShortcuts.kinds.indexOf(page.draft.kind)); onPicked: i => page.setKind(CcShortcuts.kinds[i]) }
        }
        SettingRow {
            visible: page.draft.kind !== "command"
            label: "Search"
            hint: page.draft.kind === "app" ? "An app from the menu" : page.draft.kind === "action" ? "Anything from Settings > Actions, built in or yours" : "A Settings page"
            TextField { id: search; width: 220; placeholder: "Type part of a name"; onTextChanged: page.query = text }
        }
        Repeater {
            model: page.matches
            Item {
                id: pick
                required property var modelData
                readonly property bool chosen: page.draft.id === modelData.id   // a new Settings shortcut starts on the home page
                Layout.fillWidth: true
                implicitHeight: 40
                Text {
                    id: pg
                    anchors { left: parent.left; leftMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    width: 24
                    horizontalAlignment: Text.AlignHCenter
                    text: pick.modelData.glyph
                    color: Theme.accent
                    font { family: Theme.iconFont; pixelSize: Theme.glyph }
                }
                Text {
                    anchors { left: pg.right; leftMargin: Theme.spaceS; right: choose.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                    text: pick.modelData.name
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontSize }
                }
                PillButton {
                    id: choose
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: pick.chosen ? "Chosen" : "Choose"
                    primary: !pick.chosen
                    onClicked: page.setDraft("id", pick.modelData.id)
                }
            }
        }
        Text {
            visible: page.draft.kind !== "command" && page.matches.length === 0
            Layout.fillWidth: true
            text: "Nothing matches"
            color: Theme.muted
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        SettingRow { visible: page.draft.kind === "command"; label: "Name"; hint: "Shown when you hover it"; TextField { id: labelField; width: 220; placeholder: "e.g. Backup"; onTextChanged: page.setDraft("label", text) } }
        SettingRow {
            visible: page.draft.kind === "command"
            label: "Icon"
            hint: "A Nerd Font glyph, pasted in (nerdfonts.com/cheat-sheet)"
            RowLayout {
                spacing: Theme.spaceS
                Text { text: iconField.text || "\u{F018D}"; color: Theme.text; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
                TextField { id: iconField; width: 80; placeholder: "glyph"; onTextChanged: page.setDraft("icon", text) }
            }
        }
        SettingRow { visible: page.draft.kind === "command"; label: "Command"; hint: "Runs through sh, so pipes and && work"; TextField { id: commandField; width: 320; placeholder: "e.g. notify-send hi"; onTextChanged: page.setDraft("command", text) } }
        Text {
            visible: !page.draftOk
            Layout.fillWidth: true
            text: page.draft.kind === "command" ? "Type the command to run" : "Choose one from the list"
            color: Theme.muted
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "This is your panel. Click a piece to change it, drag it to move it."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontLabel }
    }

    Item {   // wide: the panel, its options beside it; narrow: the options under it
        id: desk
        Layout.fillWidth: true
        implicitHeight: page.wide ? Math.max(side.implicitHeight, stage.height) : stage.height + 20 + side.implicitHeight

        // ---- the panel: the very view the island shows, so the two can't drift apart ----
        Rectangle {
            id: stage
            readonly property int margin: Theme.spaceL
            readonly property real s: Math.min(1, (width - margin * 2) / ControlCenter.customWidth)
            // wide: rides down beside the options as you scroll, never past their end
            readonly property real scrolled: page.flick ? (page.flick.contentY, desk.y, page.y, page.flick.contentY - desk.mapToItem(page.flick.contentItem, 0, 0).y + 16) : 0
            y: page.wide ? Math.max(0, Math.min(scrolled, desk.height - height)) : 0
            width: page.wide ? Math.min(ControlCenter.customWidth + margin * 2, page.width - 276 - 20) : parent.width
            height: panel.height * s + margin * 2
            radius: Theme.radius
            color: Theme.fill
            MouseArea { anchors.fill: parent; onClicked: page.pick = null }   // beside the panel: nothing picked
            Glass {
                id: panel
                x: (parent.width - width * stage.s) / 2; y: stage.margin
                width: ControlCenter.customWidth
                height: view.implicitHeight
                scale: stage.s
                transformOrigin: Item.TopLeft
                strong: true
                radius: ControlCenter.panelRadius
                border.width: ControlCenter.style === "borderless" ? 0 : 1
                ControlCenterView {
                    id: view
                    host: page.preview
                    shown: true
                    width: parent.width
                }
            }
        }

        ColumnLayout {
            id: side
            x: page.wide ? stage.width + 20 : 0
            y: page.wide ? 0 : stage.height + 20
            width: parent.width - x
            spacing: 20

            // ---- the picked piece ----
            SettingGroup {
                visible: page.pick !== null
                title: page.picked.label
                Layout.fillWidth: true
                Text {
                    visible: text !== ""
                    Layout.fillWidth: true
                    Layout.margins: 12
                    Layout.bottomMargin: 4
                    text: page.picked.about
                    color: Theme.subtext
                    wrapMode: Text.Wrap
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
                SettingRow {
                    visible: page.tile
                    label: "Size"
                    Choice { options: ["Large", "Small"]; index: page.large ? 0 : 1; onPicked: i => { if ((i === 0) !== page.large) page.placedIn(i === 0 ? "tiles" : "toggles", page.pick.id) } }
                }
                SettingRow {
                    visible: page.sound
                    label: "Microphone"
                    Toggle { checked: page.micShown; accessibleName: "Show the microphone"; onToggled: on => page.setMic(on) }
                }
                SettingRow {
                    visible: page.pick?.kind === "cc-head" || (!page.cards && page.pick?.id === "power")
                    label: "CPU temperature"
                    ConfigToggle { section: "controlCenter"; key: "showHardware" }
                }
                SettingRow {
                    visible: page.peers.length > 1
                    label: "Position"
                    Row {
                        spacing: 6
                        readonly property bool vertical: page.pick?.kind === "cc-row"
                        Repeater {
                            model: [-1, 1]
                            PillButton {
                                required property int modelData
                                enabled: page.place + modelData >= 0 && page.place + modelData < page.peers.length
                                text: parent.vertical ? (modelData < 0 ? "Up" : "Down") : modelData < 0 ? "Back" : "Next"
                                onClicked: page.nudge(page.pick.kind, page.pick.id, modelData)
                            }
                        }
                    }
                }
                Flow {
                    visible: page.removable
                    Layout.fillWidth: true
                    Layout.margins: 12
                    spacing: 8
                    PillButton { visible: page.pick?.kind === "cc-shortcut"; text: "Change\u2026"; onClicked: page.openShortcut(page.pick.id) }
                    PillButton { text: "Take it off"; onClicked: page.remove(page.pick.kind, page.pick.id) }
                }
            }

            // ---- what is off the panel ----
            SettingGroup {
                visible: page.offRows.length + page.offTiles.length > 0
                title: "Add to the panel"
                Layout.fillWidth: true
                Flow {
                    Layout.fillWidth: true
                    Layout.margins: 12
                    spacing: 6
                    Repeater {
                        model: page.offRows.concat(page.offTiles)
                        PillButton {
                            required property string modelData
                            text: page.addName(modelData)
                            Accessible.name: "Add " + text
                            onClicked: page.add(modelData)
                        }
                    }
                }
            }

            // ---- the look ----
            SettingGroup {
                title: "Look"
                Layout.fillWidth: true
                SettingRow {
                    label: "Style"
                    hint: ({ panel: "The panel has a thin edge", compact: "Tighter spacing", borderless: "No edge around the panel" })[Config.controlCenter.style] ?? ""
                    ConfigChoice { section: "controlCenter"; key: "style"; values: ["panel", "compact", "borderless"]; labels: ["Panel", "Compact", "Borderless"] }
                }
                SettingRow {
                    label: "Width"
                    hint: "The bar items' panels take it too"
                    ConfigSlider { section: "controlCenter"; key: "width"; from: 280; to: 460; step: 10; format: v => v + " px" }
                }
            }
        }
    }

    ResetGroup { sections: ["controlCenter"] }
}
