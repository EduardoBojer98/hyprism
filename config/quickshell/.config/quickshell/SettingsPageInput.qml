import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Keyboard: keyboard layouts (any xkb layout or variant, up to 4, the first is the
// default), the layout shortcut, key repeat, Caps Lock and Num Lock. Mouse & Touchpad: SettingsPageMouse.qml.
// Saved in settings.json (input); SettingsSync.qml writes hypr/settings/input.lua and applies it live.
ColumnLayout {
    id: page
    spacing: 20

    readonly property int maxLayouts: 4   // xkb holds at most four layouts at once
    readonly property var shortcuts: [
        { name: "Alt+Shift",  option: "grp:alt_shift_toggle" },
        { name: "Ctrl+Shift", option: "grp:ctrl_shift_toggle" },
        { name: "Caps Lock",  option: "grp:caps_toggle" },
        { name: "None",       option: "" },        // only the layout widget in the bar switches
    ]

    // settings.json input, under the names the controls use (SettingsSync.qml writes input.lua and applies it)
    readonly property var s: ({ list: Array.from(Config.input.layouts), shortcut: Config.input.shortcut, repeat_rate: Config.input.repeatRate,
                                repeat_delay: Config.input.repeatDelay, sensitivity: Config.input.sensitivity,
                                natural_scroll: Config.input.naturalScroll, tap_to_click: Config.input.tapToClick })
    readonly property var keyOf: ({ list: "layouts", shortcut: "shortcut", repeat_rate: "repeatRate", repeat_delay: "repeatDelay",
                                    sensitivity: "sensitivity", natural_scroll: "naturalScroll", tap_to_click: "tapToClick",
                                    scroll_factor: "scrollFactor" })
    // until the values written before are imported, the controls are off, so nothing can overwrite them
    readonly property bool loaded: Config.input.imported
    enabled: loaded
    opacity: loaded ? 1 : 0.5
    function set(k, v) { if (loaded) Config.set("input", keyOf[k], v) }

    // layouts: add from the search, remove, move one to the top (the default)
    property string query: ""
    readonly property var matches: {
        const q = query.trim().toLowerCase()
        if (!q) return []
        return Keyboard.catalog
            .filter(c => !s.list.some(l => l.code === c.code && l.variant === c.variant)
                         && (c.name.toLowerCase().includes(q) || c.code === q))
            .slice(0, 8)
    }
    function addLayout(c) {
        if (s.list.length >= maxLayouts) return
        set("list", s.list.concat([{ code: c.code, variant: c.variant }]))
        query = ""; search.text = ""
    }
    function removeLayout(i) { if (s.list.length > 1) set("list", s.list.filter((_, j) => j !== i)) }
    function makeFirst(i) { const l = s.list.slice(); l.unshift(l.splice(i, 1)[0]); set("list", l) }

    Text {
        visible: !page.loaded
        Layout.fillWidth: true
        text: "Couldn't read the current settings from Hyprland, so the controls are off."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }

    // the keyboard drawn here and in Settings > Shortcuts: which one, and what it can't tell us about itself
    readonly property var board: Keyboard.board
    readonly property var shape: Keyboard.shapeOf(board)
    function setShape(change) {
        Config.set("input", "boards", Object.assign({}, Config.input.boards, { [board.id]: Object.assign({}, shape, change) }))
    }
    SettingGroup {
        title: Keyboard.boards.length > 1 ? "Your keyboards" : "Your keyboard"
        visible: page.board !== null
        SettingRow {
            label: page.board ? Keyboard.boardName(page.board) : ""
            hint: ({ builtin: "The built-in keyboard", usb: "Connected by cable", bluetooth: "Connected by Bluetooth",
                     ps2: "Connected to the keyboard port",
                     receiver: "A wireless receiver or a mouse: these count as keyboards too" })[page.board?.where] ?? ""
            Choice {
                visible: Keyboard.boards.length > 1
                accessibleName: "Keyboard to show"
                options: Keyboard.boards.map(b => Keyboard.boardName(b))
                index: Keyboard.boards.indexOf(Keyboard.board)
                onPicked: i => Keyboard.pickedBoard = Keyboard.boards[i].id
            }
        }
        KeyMap { plain: true; layoutIndex: Keyboard.active; Layout.fillWidth: true; Layout.margins: Theme.spaceL; Layout.topMargin: 0 }
        SettingRow {
            label: "Size"
            hint: page.board?.size ? "Known for this model" : "This one doesn't say how large it is, so pick it if the picture is wrong"
            Choice {
                readonly property bool own: page.board?.where === "builtin"
                readonly property var sizes: own ? ["laptop", "laptopfull"] : ["laptop", "60", "65", "75", "tkl", "full"]
                options: own ? ["Laptop", "With number pad"] : ["Laptop", "60%", "65%", "75%", "No number pad", "Full size"]
                index: sizes.indexOf(page.shape.size)
                onPicked: i => page.setShape({ size: sizes[i] })
            }
        }
        SettingRow {
            label: "Keys"
            hint: ["Wide Enter key (ANSI)", "Tall Enter key, one more key beside the left Shift (ISO)", "Japanese: tall Enter key, short space bar (JIS)", "Brazilian: tall Enter key, one more key beside each Shift (ABNT)"][forms.index]
            Choice {
                id: forms
                readonly property var values: ["ansi", "iso", "jis", "abnt"]
                options: ["ANSI", "ISO", "JIS", "ABNT"]
                index: values.indexOf(page.shape.form)
                onPicked: i => page.setShape({ form: values[i] })
            }
        }
    }

    SettingGroup {
        title: "Keyboard layouts"
        Repeater {
            model: page.s.list
            Item {
                id: lay
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: 46
                Rectangle { visible: lay.index > 0; anchors { left: parent.left; right: parent.right; leftMargin: 16 } height: 1; color: Theme.stroke }
                Rectangle { // keycap, as in the bar
                    id: cap
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    width: 30; height: 18; radius: 4
                    color: "transparent"
                    border { color: Qt.alpha(Theme.text, 0.45); width: 1 }
                    Text { anchors.centerIn: parent; text: lay.modelData.code.toUpperCase(); color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontCaption; weight: Font.Bold } }
                }
                Column {
                    anchors { left: cap.right; leftMargin: 12; right: buttons.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; text: Keyboard.nameOf(lay.modelData.code, lay.modelData.variant); elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontSize } }
                    Text { visible: lay.index === 0; text: "Default"; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                }
                Row {
                    id: buttons
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    PillButton { visible: lay.index > 0; text: "Make default"; onClicked: page.makeFirst(lay.index) }
                    PillButton { visible: page.s.list.length > 1; text: "Remove"; onClicked: page.removeLayout(lay.index) }
                }
            }
        }
        SettingRow {
            saves: ["input.shortcut"]
            visible: page.s.list.length > 1
            label: "Switch layouts with"
            hint: (page.shortcuts[page.s.shortcut].option ? "Also " : "") + "Super+Ctrl+Space, or click the layout in the bar"
            Choice {
                options: page.shortcuts.map(x => x.name)
                index: page.s.shortcut
                onPicked: i => page.set("shortcut", i)
            }
        }
        SettingRow {
            visible: greeter.themed
            label: "Login screen"
            hint: "Keeps the layouts it was set up with. Update it after a change here; a terminal asks for your password"
            PillButton { text: "Use these layouts"; onClicked: BuiltinActions.inRepo("./install.sh --step greeter/10-greetd.sh") }
        }
        Process { // Hyprism's own login screen, which that step writes
            id: greeter
            property bool themed: false
            running: true
            command: ["test", "-e", "/etc/greetd/session.sh"]
            onExited: code => themed = code === 0
        }
    }

    SettingGroup {
        title: "Add a layout"
        SettingRow {
            label: "Search"
            hint: page.s.list.length >= page.maxLayouts ? "Four layouts is the most a keyboard can hold; remove one first"
                                                         : "A language or country, e.g. German, Serbian, Dvorak"
            TextField {
                id: search
                width: 220
                enabled: page.s.list.length < page.maxLayouts
                placeholder: "e.g. German"
                onTextChanged: page.query = text
                onAccepted: if (page.matches.length) page.addLayout(page.matches[0])
            }
        }
        Repeater {
            model: page.s.list.length < page.maxLayouts ? page.matches : []
            Item {
                id: hit
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: 40
                Rectangle { anchors { left: parent.left; right: parent.right; leftMargin: 16 } height: 1; color: Theme.stroke }
                Text {
                    anchors { left: parent.left; leftMargin: 16; right: addBtn.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: hit.modelData.name
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: Theme.fontSize }
                }
                PillButton { id: addBtn; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "Add"; primary: true; onClicked: page.addLayout(hit.modelData) }
            }
        }
    }

    SettingGroup {
        title: "Typing"
        SettingRow {
            label: "Try it here"
            hint: "Hold a key to feel the repeat, or switch the layout and type"
            TextField { width: 260; placeholder: "Type something"; accessibleName: "Box to try the keyboard" }
        }
        SettingRow {
            saves: ["input.repeatDelay"]
            label: "Key repeat delay"
            hint: page.s.repeat_delay + " ms before a held key repeats"
            Slider {
                width: 220
                value: (page.s.repeat_delay - 150) / 850
                onMoved: v => page.set("repeat_delay", Math.round(150 + v * 850))
            }
        }
        SettingRow {
            saves: ["input.repeatRate"]
            label: "Key repeat rate"
            hint: page.s.repeat_rate + " characters per second"
            Slider {
                width: 220
                value: (page.s.repeat_rate - 10) / 50
                onMoved: v => page.set("repeat_rate", Math.round(10 + v * 50))
            }
        }
        SettingRow {
            label: "Caps Lock key"
            hint: page.s.list.length > 1 && page.s.shortcut === 2 ? "Switches layouts now (Switch layouts with, above)"
                : "What the key does on every keyboard"
            enabled: !(page.s.list.length > 1 && page.s.shortcut === 2)
            ConfigChoice { section: "input"; key: "capsLock"; values: ["caps", "escape", "ctrl", "off"]; labels: ["Caps Lock", "Escape", "Ctrl", "Nothing"] }
        }
        SettingRow {
            label: "Num Lock on at login"
            ConfigToggle { section: "input"; key: "numlock" }
        }
    }

    // your keyboard layouts stay: only the typing options go back
    ResetGroup {
        sections: ["input"]
        keys: ["repeatRate", "repeatDelay", "numlock", "capsLock"]
    }
}
