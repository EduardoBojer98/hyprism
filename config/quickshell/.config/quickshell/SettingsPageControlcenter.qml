import Quickshell
import QtQuick
import QtQuick.Layouts

// Control Center: arrange it beside a live preview of the panel. Drag sections up and down and switch them off;
// drag a tile between Large and Small to change its size, or within a row to move it; click a tile to show or
// hide it. Saved in Config.controlCenter (sections / tiles / sliders / toggles orders and a hidden list).
ColumnLayout {
    id: page
    spacing: 20

    readonly property var hidden: Config.controlCenter.hidden
    readonly property bool wide: width >= 720
    readonly property PanelState preview: PanelState {}   // the preview's own state: nothing in it opens

    // `id` goes right before or after `target` in `group` (target "": at the end). Large and small tiles share
    // their ids, so a tile dropped on the other group leaves its old one.
    function place(group, id, target, after) {
        if (id === target) return
        const list = ControlCenter.order(group).filter(x => x !== id)
        const i = target === "" ? list.length : list.indexOf(target)
        if (i < 0) return
        list.splice(i + (after ? 1 : 0), 0, id)
        const other = group === "tiles" ? "toggles" : group === "toggles" ? "tiles" : ""
        if (other !== "") Config.set("controlCenter", other, ControlCenter.order(other).filter(x => x !== id))
        Config.set("controlCenter", group, list)
    }
    function setShown(id, on) { Config.set("controlCenter", "hidden", on ? hidden.filter(x => x !== id) : hidden.concat([id])) }
    // a hidden tile you bring back joins the end of the shown ones, where you'll see it
    function add(group, id) { place(group, id, "", false); setShown(id, true) }
    // keyboard: move `id` one step along its row (sections: all of them; tiles: the shown ones)
    function nudge(group, id, step) {
        const list = ControlCenter.order(group).filter(x => group === "sections" || !hidden.includes(x))
        const i = list.indexOf(id), j = i + step
        if (i < 0 || j < 0 || j >= list.length) return
        refocus = group + ":" + id
        place(group, id, list[j], step > 0)
    }
    // the row is rebuilt after a move, so the moved piece takes focus back when it is made again
    property string refocus
    // the page's scroll view, so the preview can stay in sight while you work down a long list
    property Item flick: null
    // looked up again once the Loader has put the page in the scroll view (at completion it may not be there yet)
    function findFlick() { let p = parent; while (p && p.contentY === undefined) p = p.parent; flick = p }
    Component.onCompleted: { findFlick(); Qt.callLater(findFlick) }
    onParentChanged: findFlick()

    Text {
        Layout.fillWidth: true
        text: "Every section and tile is a module: add or remove it, drag or use the arrows to move it, and open its options with the gear. The preview is the real panel; changes apply straight away."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontLabel }
    }

    // a section's options, edited in a sheet: whether it starts folded to one line (Config.controlCenter.folded)
    property string editing
    readonly property string editKey: editing === "audio" ? "sound" : editing
    readonly property bool editFolded: Array.from(Config.controlCenter.folded ?? []).includes(editKey)
    function setFolded(on) {
        const l = Array.from(Config.controlCenter.folded ?? []).filter(k => k !== editKey)
        Config.set("controlCenter", "folded", on ? l.concat([editKey]) : l)
    }
    SettingsSheet {
        id: sheet
        section: "controlCenter"; key: "folded"
        title: ControlCenter.info(page.editing).label
        Text {
            Layout.fillWidth: true
            text: ControlCenter.info(page.editing).about ?? ""
            wrapMode: Text.WordWrap
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
        SettingRow {
            label: "Start folded"
            hint: "Shows its title and a one-line summary; click the title in the panel to open it"
            Toggle { checked: page.editFolded; accessibleName: "Start folded"; onToggled: on => page.setFolded(on) }
        }
    }

    // ---- the foot's shortcuts: the list below edits Config.controlCenter.shortcuts, one in a sheet at a time ----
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
    function moveShortcut(i, step) {
        const l = CcShortcuts.list.slice(), j = i + step
        if (j < 0 || j >= l.length) return
        l.splice(j, 0, l.splice(i, 1)[0])
        CcShortcuts.save(l)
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

    // a tile in the editor: shown ones drag (between Large and Small too) and click to hide; hidden ones click to add.
    // Keyboard: Left / Right move it, Space shows or hides it.
    component Chip: DragItem {
        id: chip
        required property string modelData
        property var editor            // the page (inline components can't see its id)
        property string group
        readonly property var inf: ControlCenter.info(modelData)
        readonly property bool on: !editor.hidden.includes(modelData)
        readonly property bool here: ControlCenter.available(modelData)
        function flip() { on ? editor.setShown(modelData, false) : editor.add(group, modelData) }
        width: chipRow.implicitWidth + 18
        height: 30
        payload: modelData
        floatOn: editor.parent
        draggable: on   // a hidden tile is added with a click; then it can move
        radius: Theme.radius === 0 ? 0 : 15
        onClicked: flip()
        activeFocusOnTab: true
        Keys.onSpacePressed: flip()
        Keys.onReturnPressed: flip()
        Keys.onLeftPressed: if (on) editor.nudge(group, modelData, -1)
        Keys.onRightPressed: if (on) editor.nudge(group, modelData, 1)
        Component.onCompleted: if (editor.refocus === group + ":" + modelData) { forceActiveFocus(); editor.refocus = "" }
        Accessible.role: Accessible.CheckBox
        Accessible.name: (on ? "" : "Add ") + inf.label
        Accessible.description: on ? "Space hides it; drag or Left and Right move it" : ""
        Accessible.checked: on
        Accessible.onPressAction: flip()
        Rectangle {
            anchors.fill: parent
            radius: chip.radius
            // shown: a quiet filled chip, its icon in the accent; hidden: a dashed-looking outline to add it back
            color: chip.hovered ? Theme.fillHover : chip.on ? Theme.fill : "transparent"
            border { color: chip.hovered ? Theme.strokeStrong : Theme.stroke; width: 1 }
            Row {
                id: chipRow
                anchors.centerIn: parent
                spacing: 6
                Text { anchors.verticalCenter: parent.verticalCenter; text: chip.on ? chip.inf.glyph : "\u{F0415}"; color: chip.on && chip.here ? Theme.accent : Theme.muted; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.inf.label
                    color: chip.on && chip.here ? Theme.text : Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontLabel }
                }
                Text {   // shown, but this computer lacks the hardware, so the panel leaves it out
                    visible: !chip.here
                    anchors.verticalCenter: parent.verticalCenter
                    text: "not here"
                    color: Theme.muted
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
            }
        }
        DropSpot { enabled: chip.on && !chip.dragging; anchors.fill: parent; key: chip.key; owner: chip; onPlaced: (id, after) => chip.editor.place(chip.group, id, chip.modelData, after) }
        FocusRing { radius: chip.radius + 3 }
    }

    Item {   // wide: the look and the editor, the preview beside them; narrow: the preview under them
        Layout.fillWidth: true
        implicitHeight: page.wide ? Math.max(leftCol.implicitHeight, previewCol.implicitHeight) : leftCol.implicitHeight + 20 + previewCol.implicitHeight

      ColumnLayout {
        id: leftCol
        width: page.wide ? parent.width - previewCol.width - 24 : parent.width
        spacing: 20

        // ---- the look: next to the preview, so each change shows at once ---------------------------------
        SettingGroup {
            title: "Look"
            Layout.fillWidth: true
            SettingRow {
                label: "Panel style"
                hint: ({ panel: "Tiles on soft fills, the panel's large corners", compact: "Smaller tiles and tighter spacing", borderless: "Flat tiles with hairline edges, no panel border" })[Config.controlCenter.style] ?? ""
                ConfigChoice { section: "controlCenter"; key: "style"; values: ["panel", "compact", "borderless"]; labels: ["Panel", "Compact", "Borderless"] }
            }
            SettingRow {
                label: "Width"
                hint: "The flyouts of the bar's items take it too"
                ConfigSlider { section: "controlCenter"; key: "width"; from: 280; to: 460; step: 10; format: v => v + " px" }
            }
            SettingRow {
                label: "CPU temperature in Power mode"
                hint: "Shown beside the power mode; click it for the hardware settings"
                ConfigToggle { section: "controlCenter"; key: "showHardware" }
            }
        }

        // ---- the foot of the panel: round buttons you choose ------------------------------------------
        SettingGroup {
            title: "Shortcuts"
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                Layout.margins: 12
                Layout.bottomMargin: 0
                text: "The round buttons at the bottom of the panel: an app, an action, a Settings page or your own command. Up to " + CcShortcuts.max + " are shown, and a pencil after them brings you back here."
                color: Theme.subtext
                wrapMode: Text.Wrap
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
            Repeater {
                model: CcShortcuts.list
                SettingRow {
                    id: scRow
                    required property var modelData
                    required property int index
                    readonly property var d: CcShortcuts.describe(modelData)
                    label: d.label
                    hint: CcShortcuts.kindNames[Math.max(0, CcShortcuts.kinds.indexOf(modelData.kind))] + (d.ok ? "" : " \u00B7 not available here") + (index >= CcShortcuts.max ? " \u00B7 not shown, over the limit" : "")
                    Row {
                        spacing: 2
                        IslandButton { size: 26; glyphSize: Theme.glyphS; glyph: "\u{F0143}"; label: "Move " + scRow.d.label + " up"; onClicked: page.moveShortcut(scRow.index, -1) }
                        IslandButton { size: 26; glyphSize: Theme.glyphS; glyph: "\u{F0140}"; label: "Move " + scRow.d.label + " down"; onClicked: page.moveShortcut(scRow.index, 1) }
                        IslandButton { size: 26; glyphSize: Theme.glyphS; glyph: "\u{F03EB}"; label: "Edit " + scRow.d.label; onClicked: page.openShortcut(scRow.index) }
                        IslandButton { size: 26; glyphSize: Theme.glyphS; glyph: "\u{F0156}"; label: "Remove " + scRow.d.label
                                       onClicked: CcShortcuts.save(CcShortcuts.list.filter((x, i) => i !== scRow.index)) }
                    }
                }
            }
            SettingRow {
                label: ""
                PillButton { text: "+ Add shortcut"; primary: true; enabled: CcShortcuts.list.length < CcShortcuts.max; onClicked: page.openShortcut(-1) }
            }
        }

        // ---- the editor: sections, and the tiles inside them ------------------------------------------
        SettingGroup {
            id: editor
            title: "Tiles and sections"
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                Layout.margins: 12
                Layout.bottomMargin: 0
                text: "Drag a section or tile to move it; drag a tile between Large and Small to resize it. Click a tile to hide it; click one under Hidden to add it back. With the keyboard: Tab to it, arrows move it, Space shows or hides it."
                color: Theme.subtext
                wrapMode: Text.Wrap
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.margins: 8
                spacing: 6

                Repeater {
                    model: ControlCenter.order("sections")
                    DragItem {
                        id: sec
                        required property string modelData
                        readonly property var inf: ControlCenter.info(modelData)
                        readonly property bool on: !page.hidden.includes(modelData)
                        // large and small tiles take each other's tiles; the Sound card's sliders keep to themselves
                        readonly property string chipKey: inf.group === "sliders" ? "cc-slider" : "cc-tile"
                        Layout.fillWidth: true
                        implicitHeight: secCol.implicitHeight + 20
                        key: "sections"
                        payload: modelData
                        floatOn: page.parent
                        radius: Theme.radiusSmall + 2
                        activeFocusOnTab: true   // keyboard: Up / Down move it, Space shows or hides it
                        Keys.onUpPressed: page.nudge("sections", modelData, -1)
                        Keys.onDownPressed: page.nudge("sections", modelData, 1)
                        Keys.onSpacePressed: page.setShown(modelData, !on)
                        Component.onCompleted: if (page.refocus === "sections:" + modelData) { forceActiveFocus(); page.refocus = "" }
                        Accessible.role: Accessible.ListItem
                        Accessible.name: inf.label + (on ? "" : ", hidden")
                        Accessible.description: "Up and Down move it, Space shows or hides it"
                        FocusRing { radius: sec.radius + 3 }
                        Rectangle {
                            anchors.fill: parent
                            radius: sec.radius
                            color: sec.hovered ? Theme.fillHover : "transparent"
                            ColumnLayout {
                                id: secCol
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                                spacing: 8
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Text { text: "\u{F01DD}"; color: Theme.muted; font { family: Theme.iconFont; pixelSize: Theme.glyphS } }   // drag handle
                                    Text { text: sec.inf.glyph; color: sec.on ? Theme.accent : Theme.muted; font { family: Theme.iconFont; pixelSize: Theme.glyph } }
                                    Column {
                                        Layout.fillWidth: true
                                        Text {
                                            width: parent.width
                                            text: sec.inf.label
                                            elide: Text.ElideRight
                                            color: sec.on ? Theme.text : Theme.subtext
                                            font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold }
                                        }
                                        Text {
                                            width: parent.width
                                            text: sec.on ? sec.inf.about ?? "" : "Hidden"
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                            color: Theme.subtext
                                            font { family: Theme.font; pixelSize: Theme.fontCaption }
                                        }
                                    }
                                    IslandButton { visible: ["screen", "audio", "power"].includes(sec.modelData); size: 26; glyphSize: Theme.glyphS; glyph: "\u{F0493}"; label: "Options for " + sec.inf.label
                                                   onClicked: { page.editing = sec.modelData; sheet.show() } }
                                    IslandButton { size: 26; glyphSize: Theme.glyphS; glyph: "\u{F0143}"; label: "Move " + sec.inf.label + " up"; onClicked: page.nudge("sections", sec.modelData, -1) }
                                    IslandButton { size: 26; glyphSize: Theme.glyphS; glyph: "\u{F0140}"; label: "Move " + sec.inf.label + " down"; onClicked: page.nudge("sections", sec.modelData, 1) }
                                    Toggle { checked: sec.on; accessibleName: "Show " + sec.inf.label; onToggled: on => page.setShown(sec.modelData, on) }
                                }

                                // its tiles: drag to move (between Large and Small too), click to show or hide
                                Item {
                                    visible: sec.inf.group !== undefined && sec.on
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 26
                                    implicitHeight: Math.max(chips.implicitHeight, 34)
                                    DropSpot {   // the row's end, and an empty row
                                        anchors.fill: parent
                                        key: sec.chipKey
                                        mode: "fill"
                                        onPlaced: id => page.place(sec.inf.group, id, "", false)
                                    }
                                    Text {
                                        visible: chips.count === 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Drag a tile here"
                                        color: Theme.muted
                                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                                    }
                                    Flow {
                                        id: chips
                                        readonly property alias count: chipRep.count
                                        width: parent.width
                                        spacing: 6
                                        Repeater {
                                            id: chipRep
                                            model: sec.inf.group ? ControlCenter.order(sec.inf.group).filter(x => !page.hidden.includes(x)) : []
                                            Chip { editor: page; group: sec.inf.group; key: sec.chipKey }
                                        }
                                    }
                                }
                                Flow {   // the hidden ones, apart, to add back
                                    visible: sec.inf.group !== undefined && sec.on && offRep.count > 0
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 26
                                    spacing: 6
                                    Text { height: 30; verticalAlignment: Text.AlignVCenter; rightPadding: 2; text: "Hidden"; color: Theme.muted; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                                    Repeater {
                                        id: offRep
                                        model: sec.inf.group ? ControlCenter.order(sec.inf.group).filter(x => page.hidden.includes(x)) : []
                                        Chip { editor: page; group: sec.inf.group; key: sec.chipKey }
                                    }
                                }
                            }
                        }
                        DropSpot { anchors.fill: parent; key: "sections"; vertical: true; owner: sec; onPlaced: (id, after) => page.place("sections", id, sec.modelData, after) }
                    }
                }
            }
        }
      }

        // ---- the preview: the real panel body, drawn here and not clickable --------------------------------
        ColumnLayout {
            id: previewCol
            x: page.wide ? parent.width - width : (parent.width - width) / 2
            // wide: rides down beside the editor as you scroll, never past its end
            readonly property real scrolled: page.flick ? (page.flick.contentY, parent.y, page.y, page.flick.contentY - parent.mapToItem(page.flick.contentItem, 0, 0).y + 56) : 0
            y: page.wide ? Math.max(0, Math.min(scrolled, parent.height - height)) : leftCol.height + 20
            width: page.wide ? Math.min(ControlCenter.customWidth, page.width * 0.46) : Math.min(ControlCenter.customWidth, page.width)
            spacing: 8
            Text {
                text: "Preview"
                leftPadding: 4
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
            }
            Item {
                id: frame
                // fits the width and, beside the editor, the window's height too, so its foot is never off-screen
                readonly property real room: page.wide && page.flick ? page.flick.height - 170 : Infinity   // below the page title, description and the Preview label
                readonly property real s: Math.min(1, previewCol.width / ControlCenter.customWidth, room / Math.max(1, body.implicitHeight))
                Layout.fillWidth: true
                implicitHeight: panel.height * s
                Glass {
                    id: panel
                    width: ControlCenter.customWidth
                    height: body.implicitHeight
                    scale: frame.s
                    transformOrigin: Item.TopLeft
                    strong: true
                    radius: ControlCenter.panelRadius
                    border.width: ControlCenter.style === "borderless" ? 0 : 1
                    ControlCenterView {   // the very view the island shows, so the two can't drift apart
                        id: body
                        host: page.preview
                        shown: true
                        enabled: false
                        width: parent.width
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                text: "Media shows only while something plays. Tiles marked \"not here\" need hardware this computer doesn't have."
                color: Theme.subtext
                wrapMode: Text.Wrap
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
        }
    }

    ResetGroup { sections: ["controlCenter"] }
}
