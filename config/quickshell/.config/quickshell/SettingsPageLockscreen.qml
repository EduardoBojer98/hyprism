import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Lock Screen: a live preview (with the password field's states), the three designs as pictures of themselves
// (LockScreen.layout), the modules each one is built from, and your background: the desktop wallpaper or any
// picture from the wallpaper folders, with blur and brightness. Saved in Config.lockscreen; ThemeSync writes
// hypr/settings/hyprlock-theme.conf, read the next time the screen locks. Fonts and colours come from the theme.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var l: Config.lockscreen
    readonly property string picture: l.wallpaper || Wallpapers.still(Wallpapers.current)
    readonly property var designs: [
        { id: "horizon", name: "Horizon", hint: "A huge clock on the picture" },
        { id: "tiles",   name: "Tiles",   hint: "A tile for each module" },
        { id: "column",  name: "Column",  hint: "A panel beside the picture" },
    ]
    // what every design is built from: on/off settings and the widgets list. `where` = its place in each design
    readonly property var modules: [
        { key: "date",       name: "Date",            icon: "\u{F00ED}", where: { horizon: "Over the clock", tiles: "The coloured tile", column: "Top of the panel" } },
        { key: "user",       name: "You",             icon: "\u{F0004}", where: { horizon: "Over the password", tiles: "Over the password", column: "Over the password" } },
        { key: "greeting",   name: "Greeting",        icon: "\u{F1821}", where: { horizon: "In place of your name", tiles: "In place of your name", column: "In place of your name" } },
        { widget: "battery", name: "Battery",         icon: "\u{F0079}", where: { horizon: "Top-right corner", tiles: "A small tile", column: "Top-right corner" } },
        { widget: "layout",  name: "Keyboard layout", icon: "\u{F030C}", where: { horizon: "In the password field", tiles: "A small tile", column: "In the password field" } },
        { widget: "media",   name: "Now playing",     icon: "\u{F075A}", where: { horizon: "Bottom of the screen", tiles: "A small tile", column: "Bottom-right corner" } },
    ].filter(m => m.widget !== "battery" || Sys.hasBattery)
    function isOn(m) { return m.key ? page.l[m.key] : page.l.widgets.includes(m.widget) }
    function flip(m) {
        if (m.key) Config.set("lockscreen", m.key, !page.l[m.key])
        else Config.set("lockscreen", "widgets", isOn(m) ? page.l.widgets.filter(w => w !== m.widget) : Array.from(page.l.widgets).concat([m.widget]))
    }
    property string field: "idle"   // the big preview's password field state (preview only)

    // one design, drawn as the lock screen it gives
    component Design: Item {
        id: card
        required property var modelData
        readonly property bool chosen: LockScreen.style === modelData.id
        function pick() { Config.set("lockscreen", "style", modelData.id) }
        Layout.fillWidth: true
        Layout.preferredWidth: 1   // equal thirds, whatever the hints' length
        Layout.alignment: Qt.AlignTop
        implicitHeight: words.y + words.height
        activeFocusOnTab: true
        Keys.onReturnPressed: pick()
        Keys.onSpacePressed: pick()
        Accessible.role: Accessible.RadioButton
        Accessible.name: modelData.name
        Accessible.description: modelData.hint
        Accessible.checked: chosen
        Accessible.onPressAction: pick()
        LockPreview {
            id: pic
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 4 }
            height: Math.round(width * 10 / 16)
            radius: Theme.radiusSmall
            source: page.picture
            blur: page.l.blur
            brightness: page.l.brightness
            style: card.modelData.id
        }
        Rectangle {
            id: frame
            anchors { fill: pic; margins: card.chosen ? -4 : 0 }
            radius: Theme.radiusSmall + (card.chosen && Theme.radiusSmall > 0 ? 4 : 0)
            color: "transparent"
            border { color: card.chosen ? Theme.accent : area.containsMouse ? Theme.strokeStrong : Theme.stroke; width: card.chosen ? 2 : 1 }
            FocusRing { visible: card.activeFocus }
        }
        Column {
            id: words
            anchors { left: pic.left; right: pic.right; top: pic.bottom; topMargin: Theme.spaceM }
            spacing: 2
            Text {
                width: parent.width
                text: card.modelData.name
                color: card.chosen ? Theme.accent : Theme.text
                font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold }
            }
            Text {
                width: parent.width
                text: card.modelData.hint
                wrapMode: Text.Wrap
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontCaption }
            }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.pick() }
    }

    // one module: a click anywhere on it turns it on or off
    component Module: Rectangle {
        id: mod
        required property var modelData
        readonly property bool on: page.isOn(modelData)
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Math.max(56, modWords.implicitHeight + 2 * Theme.spaceM)
        radius: Theme.radiusSmall
        color: modArea.containsMouse ? Theme.fillHover : on ? Theme.fill : "transparent"
        border { color: modArea.containsMouse ? Theme.strokeStrong : Theme.stroke; width: 1 }
        activeFocusOnTab: true
        Keys.onReturnPressed: page.flip(modelData)
        Keys.onSpacePressed: page.flip(modelData)
        Accessible.role: Accessible.CheckBox
        Accessible.name: modelData.name
        Accessible.checked: on
        Accessible.onPressAction: page.flip(modelData)
        Text {
            id: modIcon
            anchors { left: parent.left; leftMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
            width: 24
            horizontalAlignment: Text.AlignHCenter
            text: mod.modelData.icon
            color: mod.on ? Theme.accent : Theme.muted
            font { family: Theme.iconFont; pixelSize: Theme.glyphL }
        }
        Column {
            id: modWords
            anchors { left: modIcon.right; leftMargin: Theme.spaceM; right: modSwitch.left; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
            Text { width: parent.width; elide: Text.ElideRight; text: mod.modelData.name; color: mod.on ? Theme.text : Theme.subtext
                   font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium } }
            Text { width: parent.width; elide: Text.ElideRight; text: mod.on ? mod.modelData.where[LockScreen.style] : "Off"; color: Theme.subtext
                   font { family: Theme.font; pixelSize: Theme.fontCaption } }
        }
        Toggle {
            id: modSwitch
            anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter }
            activeFocusOnTab: false   // the tile is the control
            Accessible.ignored: true
            checked: mod.on
        }
        MouseArea { id: modArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.flip(mod.modelData) }
        FocusRing {}
    }

    // ---- preview and designs --------------------------------------------------------------------
    LockPreview {
        Layout.fillWidth: true
        Layout.maximumWidth: 620   // the designs below stay in view with it
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredHeight: width * 10 / 16
        radius: Theme.radiusLarge
        source: page.picture
        blur: page.l.blur
        brightness: page.l.brightness
        field: page.field
        Rectangle { anchors.fill: parent; radius: Theme.radiusLarge; color: "transparent"; border { color: Theme.stroke; width: 1 } }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceL
        Repeater { model: page.designs; Design {} }
    }
    // No "try it" button: hyprlock quit without a password (grace period, SIGUSR1) counts as a failed
    // login, and three of those lock the account for 10 minutes (pam_faillock, seen 2026-11-01).
    SettingGroup {
        SettingRow {
            label: "Preview the password field"
            hint: "Changes are used the next time the screen locks (Super+L)"
            Choice {   // how the password field looks as you use it
                options: ["Waiting", "Typing", "Wrong", "Caps Lock"]
                index: ["idle", "typing", "wrong", "caps"].indexOf(page.field)
                onPicked: i => page.field = ["idle", "typing", "wrong", "caps"][i]
            }
        }
    }

    // ---- modules --------------------------------------------------------------------------------
    SettingGroup {
        title: "Modules"
        GridLayout {
            Layout.fillWidth: true
            Layout.margins: Theme.spaceM
            columns: page.width >= 520 ? 2 : 1
            columnSpacing: Theme.spaceS
            rowSpacing: Theme.spaceS
            Repeater { model: page.modules; Module {} }
        }
        SettingRow {
            label: "Your picture"
            hint: page.l.avatar !== "" ? page.l.avatar.split("/").pop() : page.l.user ? "None: your initial on a disc" : "Shown with the You module"
            Row {
                spacing: Theme.spaceS
                PillButton { text: page.l.avatar !== "" ? "Change…" : "Choose…"; onClicked: avatarPick.running = true }
                PillButton { visible: page.l.avatar !== ""; text: "Remove"; onClicked: Config.set("lockscreen", "avatar", "") }
            }
            // GTK file dialog (zenity), like the theme pickers (ThemeAdder); only a plain path is saved
            Process {
                id: avatarPick
                command: ["zenity", "--file-selection", "--title=Your picture", "--filename=" + Quickshell.env("HOME") + "/Pictures/", "--file-filter=Pictures | *.png *.jpg *.jpeg *.webp"]
                stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f && /^[^\n#]+$/.test(f)) Config.set("lockscreen", "avatar", f) } }
            }
        }
        SettingRow {   // the same setting as the island clock's (Settings › Menu Bar › Island)
            label: "24-hour time"
            hint: (Config.bar.clock24 ? "14:40" : "2:40 PM") + ". Shared with the island's clock in the top bar"
            ConfigToggle { section: "bar"; key: "clock24" }
        }
    }

    // ---- background ---------------------------------------------------------------------------
    SettingGroup {
        title: "Background"
        SettingRow {
            label: "Picture"
            hint: page.l.wallpaper ? page.l.wallpaper.split("/").pop() : "Changes along with the desktop wallpaper"
            Choice {
                options: ["Desktop wallpaper", "Choose a picture"]
                index: page.l.wallpaper || chooser.open ? 1 : 0
                onPicked: i => { chooser.open = i === 1; if (i === 0) Config.set("lockscreen", "wallpaper", "") }
            }
        }
        Item {
            id: chooser
            property bool open: false
            visible: open || page.l.wallpaper !== ""
            Layout.fillWidth: true
            implicitHeight: pics.implicitHeight + 28
            Text {
                visible: Wallpapers.images.length === 0
                anchors { left: parent.left; right: parent.right; margins: 16; verticalCenter: parent.verticalCenter }
                text: "No pictures yet. Add a folder in Appearance > Wallpaper."
                color: Theme.muted
                font { family: Theme.font; pixelSize: Theme.fontLabel }
            }
            Flow {
                id: pics
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 8
                Repeater {
                    model: Wallpapers.images.filter(p => !Wallpapers.isVideo(p))   // the lock screen shows pictures only
                    Rectangle {
                        id: pic
                        required property string modelData
                        readonly property bool current: page.l.wallpaper === modelData
                        width: 120; height: 75
                        radius: Theme.radiusSmall
                        color: Theme.fill
                        border { color: current ? Theme.accent : "transparent"; width: 2 }
                        Image {
                            anchors { fill: parent; margins: 2 }
                            source: "file://" + pic.modelData
                            sourceSize.width: 240
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Config.set("lockscreen", "wallpaper", pic.modelData); Accessible.role: Accessible.Button; Accessible.name: "Lock screen wallpaper"; Accessible.onPressAction: Config.set("lockscreen", "wallpaper", pic.modelData) }
                    }
                }
            }
        }
        SettingRow {
            label: "Blur"
            ConfigSlider { section: "lockscreen"; key: "blur"; from: 0; to: 6; step: 1; format: v => v === 0 ? "Off" : ["", "Light", "Light", "Medium", "Strong", "Strong", "Frosted"][v] }
        }
        SettingRow {
            label: "Brightness"
            hint: "Darker keeps the clock easy to read on bright pictures"
            ConfigSlider { section: "lockscreen"; key: "brightness"; from: 0.3; to: 1; step: 0.02; format: v => Math.round(v * 100) + "%" }
        }
        SettingRow {
            label: "Colours from its picture"
            hint: !page.l.wallpaperColours ? "Off: the desktop's accent colours"
                : WallpaperColours.lockAccent ? "The accents come from the picture behind them"
                : "Nothing colourful in this picture: the desktop's accents stay"
            ConfigToggle { section: "lockscreen"; key: "wallpaperColours" }
        }
    }

    ResetGroup { sections: ["lockscreen"] }
}
