import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Workspaces: which one each screen starts on, and whether they are dynamic (made when needed on the screen you're on)
// or fixed (always there, each on the screen you give it). What a screen was given counts only while it is connected.
// Config.workspaces; SettingsSync writes hypr/settings/workspaces.lua (read by modules/monitors.lua) and reloads Hyprland.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var c: Config.workspaces
    readonly property bool fixed: c.mode === "fixed"
    // the connected screens, left to right, then screens you gave something that aren't connected now
    readonly property var monitors: Hyprland.monitors.values.filter(m => Machine.realScreen(m.name)).sort((a, b) => a.x - b.x || a.y - b.y)
    readonly property var connected: monitors.map(m => Displays.keyOf(m, Hyprland.monitors.values))   // saved by description (see Displays.keyOf)
    readonly property var screens: connected.concat(Array.from(new Set((fixed ? Object.values(c.screens) : []).concat(Object.keys(c.starts)))).filter(s => s && !connected.includes(s)))
    function monitorOf(key) { return Hyprland.monitors.values.find(m => Displays.matches(key, m)) ?? null }
    function label(key) {
        const m = monitorOf(key)
        return !m ? key.split(" ")[0] : m.name.startsWith("eDP") ? "Laptop" : (m.model || m.description || key).split(" ")[0] || key
    }
    readonly property var count: Array.from({ length: c.count }, (_, i) => i + 1)
    function startOf(key) { return c.starts[key] ?? 0 }                                               // 0 = automatic
    function screenOf(n) { return c.screens[String(n)] ?? Object.keys(c.starts).find(k => c.starts[k] === n) ?? "" }   // as modules/monitors.lua reads it
    // a workspace starts one screen only: the last one you gave it to
    function setStart(key, n) {
        const s = {}
        for (const k of Object.keys(c.starts)) if (k !== key && c.starts[k] !== n) s[k] = c.starts[k]
        if (n) s[key] = n
        Config.set("workspaces", "starts", s)
    }
    function assign(n, key) {
        const s = Object.assign({}, c.screens), st = Object.keys(c.starts).find(k => c.starts[k] === n)
        if (key) s[String(n)] = key; else delete s[String(n)]
        if (st && st !== key) setStart(st, 0)
        Config.set("workspaces", "screens", s)
    }
    function forget(key) {
        const s = {}
        for (const n of Object.keys(c.screens)) if (c.screens[n] !== key) s[n] = c.screens[n]
        setStart(key, 0)
        Config.set("workspaces", "screens", s)
    }
    readonly property var free: count.filter(n => screenOf(n) === "")

    // the rows below: the fixed ones, or those that exist now and those you named
    readonly property var numbers: Array.from(new Set((fixed ? Array.from({ length: c.count }, (_, i) => i + 1) : Object.keys(c.names).map(Number))
        .concat(Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0)))).sort((a, b) => a - b)
    function rename(n, text) {
        const name = text.trim().slice(0, 24), all = Object.assign({}, c.names)
        if (name === (all[String(n)] ?? "")) return
        if (name) all[String(n)] = name; else delete all[String(n)]
        Config.set("workspaces", "names", all)
    }

    // ---- one card per screen: what it starts on and, when fixed, the workspaces it keeps
    SettingGroup {
        title: "Your screens"
        SettingRow {
            label: "Fixed workspaces per screen"
            saves: ["workspaces.mode"]
            hint: page.fixed ? "On: always there, each on the screen you pick below" : "Off: made when you go to one, on the screen you're working on; gone when empty"
            Toggle { checked: page.fixed; onToggled: on => Config.set("workspaces", "mode", on ? "fixed" : "dynamic") }
        }
        SettingRow {
            saves: ["workspaces.count"]
            visible: page.fixed
            label: "How many"
            hint: "Super+1 … Super+0 go to them; Super+Shift+number sends a window there"
            Choice {
                accessibleName: "How many workspaces"
                options: ["2", "3", "4", "5", "6", "7", "8", "9", "10"]
                index: Math.max(0, page.c.count - 2)
                onPicked: i => Config.set("workspaces", "count", i + 2)
            }
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.margins: 12
            columns: Math.max(1, Math.min(page.screens.length, Math.floor((width + columnSpacing) / (210 + columnSpacing))))
            columnSpacing: 12
            rowSpacing: 12
            Repeater {
                model: ScriptModel { values: page.screens }
                Rectangle {
                    id: card
                    required property string modelData
                    readonly property var monitor: page.monitorOf(modelData)
                    readonly property int start: page.startOf(modelData)
                    readonly property var kept: page.count.filter(n => page.screenOf(n) === modelData)
                    // what it can start on: with fixed ones, only those it keeps
                    readonly property var choices: page.fixed ? kept : [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
                    readonly property int shows: choices.includes(start) ? start : page.fixed ? kept[0] ?? 0 : 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    implicitHeight: inside.implicitHeight + 24
                    radius: Theme.radius
                    color: Theme.fill
                    border { color: Theme.stroke; width: 1 }

                    ColumnLayout {
                        id: inside
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                        spacing: 10
                        opacity: card.monitor ? 1 : 0.6

                        Rectangle {   // the screen in its own shape, with the workspace it starts on
                            Layout.alignment: Qt.AlignHCenter
                            readonly property bool turned: (card.monitor?.lastIpcObject?.transform ?? 0) % 2 === 1
                            readonly property real shape: card.monitor ? card.monitor.width / Math.max(1, card.monitor.height) : 16 / 9
                            Layout.preferredHeight: 84
                            Layout.preferredWidth: Math.min(inside.width, 84 * (turned ? 1 / shape : shape))
                            radius: Theme.radiusSmall
                            color: card.monitor ? Theme.accentWash : "transparent"
                            border { color: card.monitor ? Theme.accent : Theme.strokeStrong; width: 1 }
                            Text {
                                anchors.centerIn: parent
                                text: card.shows || "Auto"
                                color: card.shows && card.monitor ? Theme.accent : Theme.subtext
                                font { family: Theme.displayFont; pixelSize: card.shows ? Theme.fontHero : Theme.fontTitle; weight: Theme.displayWeight }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: page.label(card.modelData); color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold } }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: card.monitor ? card.monitor.name + "  ·  " + card.monitor.width + " × " + card.monitor.height : "Not connected"
                                color: Theme.subtext
                                font { family: Theme.font; pixelSize: Theme.fontCaption }
                            }
                        }
                        Text { text: "Starts on"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                        Dropdown {
                            Layout.fillWidth: true
                            Layout.topMargin: -6
                            readonly property string auto: page.fixed ? "Its lowest" : "Automatic"
                            function text(n) { const name = page.c.names[String(n)]; return "Workspace " + n + (name ? "  " + name : "") }
                            accessibleName: "Workspace " + page.label(card.modelData) + " starts on"
                            options: [auto].concat(card.choices.map(text))
                            current: card.choices.includes(card.start) ? text(card.start) : auto
                            onPicked: v => page.setStart(card.modelData, card.choices.find(n => text(n) === v) ?? 0)
                        }
                        Text { visible: page.fixed; text: "Keeps"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                        Flow {
                            visible: page.fixed
                            Layout.fillWidth: true
                            Layout.topMargin: -6
                            spacing: 6
                            Repeater {
                                model: page.count
                                Rectangle {
                                    id: chip
                                    required property int modelData
                                    readonly property string at: page.screenOf(modelData)
                                    readonly property bool on: at === card.modelData
                                    function press() { page.assign(modelData, on ? "" : card.modelData) }
                                    width: Math.max(30, Theme.hit); height: width
                                    radius: Theme.radiusSmall
                                    color: on ? Theme.accent : area.containsMouse ? Theme.fillHover : "transparent"
                                    border { color: on ? Theme.accent : Theme.stroke; width: 1 }
                                    activeFocusOnTab: true
                                    Accessible.role: Accessible.CheckBox
                                    Accessible.name: "Workspace " + modelData + " on " + page.label(card.modelData)
                                    Accessible.checkable: true
                                    Accessible.checked: on
                                    Accessible.onPressAction: press()
                                    Keys.onSpacePressed: press()
                                    Keys.onReturnPressed: press()
                                    FocusRing {}
                                    Text {
                                        anchors.centerIn: parent
                                        text: chip.modelData
                                        color: chip.on ? Theme.accentText : chip.at ? Theme.muted : Theme.text   // faint: another screen has it
                                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
                                    }
                                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.press() }
                                    ToolTipText { shown: area.containsMouse && chip.at !== "" && !chip.on; text: "On " + page.label(chip.at) + " now; a click moves it here" }
                                }
                            }
                        }
                        PillButton { visible: !card.monitor; text: "Forget"; Accessible.name: "Forget " + page.label(card.modelData); onClicked: page.forget(card.modelData) }
                    }
                }
            }
        }
        SettingRow {
            label: "Show them now"
            hint: "Screens go to their workspace when you log in or plug one in. This does it right away"
            PillButton { text: "Show"; enabled: (page.fixed ? Object.values(page.c.screens) : []).concat(Object.keys(page.c.starts)).some(k => page.connected.includes(k)); onClicked: Quickshell.execDetached(["hyprctl", "eval", "show_starts()"]) }
        }
        SettingRow {
            visible: !page.fixed
            label: "New workspace button"
            hint: "A + after the workspaces in the bar: a click opens a new one on that screen and goes there"
            ConfigToggle { section: "workspaces"; key: "newButton" }
        }
    }
    Text {
        Layout.fillWidth: true
        text: (page.fixed && page.free.length ? "On no screen: " + page.free.join(", ") + ". They open on the screen you're on. " : "")
            + "Unplug a screen and its workspaces work like any other; plug it back in and your choice returns."
        wrapMode: Text.WordWrap
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }

    SettingGroup {
        title: "Names"
        Repeater {
            model: ScriptModel { values: page.numbers }
            Item {
                id: line
                required property int modelData
                required property int index
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
                readonly property bool here: ws?.focused ?? false
                readonly property var apps: Array.from(new Set((ws?.toplevels.values ?? []).map(t => t.wayland?.appId ?? "").filter(a => a)))
                Layout.fillWidth: true
                implicitHeight: 52
                Rectangle { visible: line.index > 0; anchors { left: parent.left; right: parent.right; leftMargin: 16 } height: 1; color: Theme.stroke }
                Rectangle {   // as in the bar: tinted with an accent number where you are
                    id: badge
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    width: 40; height: 28
                    radius: Theme.radius === 0 ? 0 : height / 2
                    color: line.here ? Qt.alpha(Theme.accent, 0.24) : Theme.fillHover
                    Text {
                        anchors.centerIn: parent
                        text: line.modelData
                        color: line.here ? Theme.accent : Theme.text
                        font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
                    }
                }
                TextField {
                    id: name
                    anchors { left: badge.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    width: Math.min(220, parent.width * 0.36)
                    placeholder: "Name it"
                    accessibleName: "Name of workspace " + line.modelData
                    readonly property string saved: page.c.names[String(line.modelData)] ?? ""
                    onSavedChanged: if (text.trim() !== saved) text = saved
                    Component.onCompleted: text = saved
                    onTextChanged: page.rename(line.modelData, text)
                }
                Row {
                    anchors { left: name.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    spacing: Theme.spaceXs
                    Repeater {
                        model: line.apps.slice(0, 5)
                        IconImage { required property string modelData; implicitSize: Theme.iconMedium; source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData)?.icon ?? "", "application-x-executable") }
                    }
                    Text {
                        visible: line.apps.length === 0
                        text: "Empty"
                        color: Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption }
                    }
                }
                Text {
                    anchors { right: go.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    visible: page.connected.length > 1
                    text: line.ws?.monitor ? page.label(Displays.keyOf(line.ws.monitor, Hyprland.monitors.values)) : ""
                    color: Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontCaption }
                }
                PillButton {
                    id: go
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    enabled: !line.here
                    text: line.here ? "You're here" : "Go"
                    onClicked: Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ workspace = "${line.modelData}" })`])
                }
            }
        }
    }
    Text {
        Layout.fillWidth: true
        text: "Names show when you point at a workspace in the menu bar, in Mission Control and in App Rules."
        wrapMode: Text.WordWrap
        color: Theme.subtext
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }

    SettingGroup {
        title: "Shortcuts"
        SettingRow {
            label: "Go along with a window you send"
            hint: "Super+Shift+number moves the window. Off: you stay where you are"
            ConfigToggle { section: "windows"; key: "followSent" }
        }
        SettingRow {
            label: "Same shortcut goes back"
            hint: "Pressing the shortcut of the workspace you're on returns to the last one"
            ConfigToggle { section: "windows"; key: "backAndForth" }
        }
    }

    ResetGroup { sections: ["workspaces", "windows"]; keys: ["mode", "count", "screens", "starts", "names", "newButton", "followSent", "backAndForth"] }
}
