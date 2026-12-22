import QtQuick
import QtQuick.Layouts

// Appearance: the desktop's one look (Lumen, Themes.qml) and your changes to it: light or dark, colours, shape,
// text and window motion. Changes are saved in Config.appearance.custom and apply everywhere at once; Reset is
// at the end.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var a: Config.appearance
    readonly property var base: Themes.get(a.theme)          // the theme as shipped
    readonly property var r: Theme.current                     // with your adjustments
    readonly property var mine: (a.custom ?? {})[a.theme] ?? {}
    // bundled fonts first, then every other installed family
    readonly property var fonts: {
        const own = ["Outfit", "IBM Plex Sans", "Archivo", "Martian Mono", "Cantarell", "JetBrainsMono Nerd Font", "Inter"]
        return own.concat(Qt.fontFamilies().filter(f => !own.includes(f) && !/Nerd Font|Emoji|Symbols/.test(f)))
    }
    // the colours offered as accents
    readonly property var swatches: [
        "#ff9e7a", "#ffb000", "#b6ff3b", "#9fd18b", "#5ad1c2", "#5b9cff", "#3584e4", "#8ab4ff", "#c7a3ff", "#ff6b8a", "#ff3b1f", "#e30613", "#f2d48a", "#e8e8ea", "#1a1a1a"]   // palette

    // second colours: neon, cool and warm partners for any accent
    readonly property var swatches2: [
        "#ff4ad8", "#00e5ff", "#5ad1c2", "#5b9cff", "#8ab4ff", "#c7a3ff", "#9d7bff", "#ff6b8a", "#ff5f2e", "#ffb000", "#f2d48a", "#9fd18b", "#b6ff3b", "#e8e8ea", "#1a1a1a"]   // palette

    function adjust(key, value) { return Themes.adjust(key, value) }

    // the desktop's own colour first, then the palette
    component Swatches: Flow {
        id: sws
        property string key
        property string name
        property string own
        property color current
        property var colours: []
        width: 8 * 28
        spacing: 4
        Repeater {
            model: [sws.own].concat(sws.colours.filter(c => c !== sws.own))
            Rectangle {
                id: sw
                required property string modelData
                required property int index
                readonly property bool chosen: String(sws.current).slice(0, 7) === modelData
                width: 24; height: 24; radius: Math.min(12, Theme.radiusSmall + 4)
                color: modelData
                border { color: chosen ? Theme.text : Theme.stroke; width: chosen ? 2 : 1 }
                MouseArea { id: swArea; Accessible.role: Accessible.Button; Accessible.name: sws.name + " " + sw.modelData; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.adjust(sws.key, sw.index === 0 ? undefined : sw.modelData) }
                ToolTipText { shown: swArea.containsMouse; text: sw.modelData }
            }
        }
    }
    function hex(t) {
        let h = String(t).trim().replace(/^#/, "")
        if (/^[0-9a-fA-F]{3}$/.test(h)) h = h.split("").map(ch => ch + ch).join("")
        return /^[0-9a-fA-F]{6}$/.test(h) ? "#" + h.toLowerCase() : ""
    }

    // ---- looks you saved: everything this page sets, under a name
    readonly property var savedKeys: ["mode", "desktopMode", "appMode", "wallpaperColours", "fontScale"]
    function lookNow() {
        const o = { custom: JSON.parse(JSON.stringify(mine)) }
        for (const k of savedKeys) o[k] = a[k]
        return o
    }
    // the same whatever order the parts are in
    function sorted(o) { return o && typeof o === "object" ? Object.keys(o).sort().map(k => [k, sorted(o[k])]) : o }
    function wears(look) { return JSON.stringify(sorted(look)) === JSON.stringify(sorted(lookNow())) }
    function saveLook(name) {
        const all = JSON.parse(JSON.stringify(a.looks ?? {}))
        all[name] = lookNow()
        Config.set("appearance", "looks", all)
    }
    function dropLook(name) {
        const all = JSON.parse(JSON.stringify(a.looks ?? {}))
        delete all[name]
        Config.set("appearance", "looks", all)
    }
    function useLook(look) {
        const all = JSON.parse(JSON.stringify(a.custom ?? {}))
        if (Object.keys(look.custom ?? {}).length) all[a.theme] = look.custom; else delete all[a.theme]
        Config.set("appearance", "custom", all)
        for (const k of savedKeys) if (look[k] !== undefined) Config.set("appearance", k, look[k])
    }

    DesktopPreview { Layout.fillWidth: true; show: "theme" }

    SettingGroup {
        title: "My looks"
        Repeater {
            model: Object.keys(page.a.looks ?? {})
            SettingRow {
                id: saved
                required property string modelData
                readonly property var look: page.a.looks[modelData] ?? {}
                readonly property bool worn: page.wears(look)
                label: modelData
                hint: worn ? "In use" : ""
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Repeater {
                        model: saved.look.wallpaperColours ? [] : [saved.look.custom?.accent ?? page.base.colour.accent, saved.look.custom?.accent2 ?? saved.look.custom?.accent ?? page.base.colour.accent2]
                        Rectangle { required property string modelData; width: 16; height: 16; radius: Theme.radius === 0 ? 0 : 8; color: modelData; border { color: Theme.stroke; width: 1 } }
                    }
                }
                PillButton { visible: !saved.worn; text: "Use"; Accessible.name: "Use " + saved.modelData; onClicked: page.useLook(saved.look) }
                PillButton { text: "Remove"; Accessible.name: "Remove " + saved.modelData; onClicked: page.dropLook(saved.modelData) }
            }
        }
        SettingRow {
            label: "Save this look"
            hint: "Mode, colours, corners, font and motion, to come back to"
            TextField { id: lookName; width: 170; placeholder: "Name"; accessibleName: "Name of the look"; onAccepted: saveIt.clicked() }
            PillButton {
                id: saveIt
                text: page.a.looks?.[lookName.text.trim()] ? "Replace" : "Save"
                enabled: lookName.text.trim() !== ""
                onClicked: { if (!enabled) return; page.saveLook(lookName.text.trim().slice(0, 40)); lookName.text = "" }
            }
        }
    }

    SettingGroup {
        title: "Mode"
        SettingRow {
            label: "Light or dark"
            hint: page.a.mode === "mixed" ? "The desktop in one version, apps in the other, as Windows' Custom mode does"
                : page.a.mode === "wallpaper" ? (WallpaperColours.bright < 0 ? "Works with a picture of your own; with the default picture it stays dark"
                    : "Your wallpaper is " + (Theme.light ? "bright, so the light" : "dark, so the dark") + " version shows; it changes with the picture")
                : "The " + (Theme.light ? "light" : "dark") + " version; panels, windows, apps, the terminal and the default wallpaper follow"
            ConfigChoice { section: "appearance"; key: "mode"; own: page.base.dark ? "dark" : "light"; values: ["light", "dark", "wallpaper", "mixed"]; labels: ["Light", "Dark", "Wallpaper", "Mixed"] }
        }
        SettingRow {
            visible: page.a.mode === "mixed"
            label: "Desktop"
            hint: "Menu bar, dock, panels, notifications, the lock screen and window frames"
            ConfigChoice { section: "appearance"; key: "desktopMode"; values: ["light", "dark"]; labels: ["Light", "Dark"] }
        }
        SettingRow {
            visible: page.a.mode === "mixed"
            label: "Apps"
            hint: "App windows and their title bars, the terminal, file manager and the rest. Apps open before the switch may need a restart"
            ConfigChoice { section: "appearance"; key: "appMode"; values: ["light", "dark"]; labels: ["Light", "Dark"] }
        }
        SettingRow {
            label: "Default wallpaper"
            hint: "The Lumen picture, in light or dark; off keeps yours. Picking one on the Wallpaper page turns this off"
            ConfigToggle { section: "appearance"; key: "wallpaper" }
        }
    }

    SettingGroup {
        title: "Colours"
        SettingRow {
            label: "From the wallpaper"
            hint: page.a.wallpaperColours ? "The accent and second colour are taken from your picture; the choices below wait until this is off"
                                          : "Off: the colours below"
            ConfigToggle { section: "appearance"; key: "wallpaperColours" }
        }
        SettingRow {
            enabled: !page.a.wallpaperColours
            opacity: enabled ? 1 : 0.45
            label: "Accent"
            saves: ["theme.accent"]
            hint: "Toggles, selection, the active workspace, the bell and the window frame. Kept readable in light and dark"
            Swatches { key: "accent"; name: "Accent colour"; own: page.base.colour.accent; current: Theme.accent; colours: page.swatches }
            TextField {
                width: 88
                placeholder: "#hex"
                text: page.mine.accent ?? ""
                invalid: text !== "" && page.hex(text) === ""
                // empty: back to the default; a bad value is refused (the field stays red), never saved
                onAccepted: { if (text.trim() === "") page.adjust("accent", undefined); else if (page.hex(text) !== "") page.adjust("accent", page.hex(text)) }
            }
        }
        SettingRow {
            enabled: !page.a.wallpaperColours
            opacity: enabled ? 1 : 0.45
            label: "Second colour"
            saves: ["theme.accent2"]
            hint: page.mine.accent2 ? "Window frame gradients, glows and highlights" : page.mine.accent ? "Follows your accent; pick one to set it yourself" : "Window frame gradients, glows and highlights"
            Swatches { key: "accent2"; name: "Second colour"; own: page.base.colour.accent2; current: Theme.accent2; colours: page.swatches2 }
            TextField {
                width: 88
                placeholder: "#hex"
                text: page.mine.accent2 ?? ""
                invalid: text !== "" && page.hex(text) === ""
                onAccepted: { if (text.trim() === "") page.adjust("accent2", undefined); else if (page.hex(text) !== "") page.adjust("accent2", page.hex(text)) }
            }
        }
    }

    SettingGroup {
        title: "Shape"
        AdjustSlider { label: "Corners"; hint: "Panels, menus and windows"; key: "radius"; value: page.r.shape.radius; from: 0; to: 28; unit: " px" }
        SettingRow {
            label: "Gaps, borders, shadow and blur"
            hint: "How windows look is on its own page"
            PillButton { text: "Window Look"; onClicked: SettingsApp.show("windowlook") }
        }
    }

    SettingGroup {
        title: "Text"
        SettingRow {
            label: "Font"
            saves: ["theme.font"]
            Dropdown { width: 200; options: page.fonts; current: page.r.font.ui; onPicked: v => page.adjust("font", v === page.base.font.ui ? undefined : v) }
        }
        AdjustSlider { label: "Text size"; hint: "Body text in the shell; the rest scales from it"; key: "size"; value: page.r.font.size; from: 11; to: 18; unit: " px" }
        SettingRow {
            label: "Scale all text"
            hint: "On top of the text size, on every screen"
            ConfigSlider { section: "appearance"; key: "fontScale"; from: 0.85; to: 1.25; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
    }

    readonly property var lookKeys: ["accent", "accent2", "radius", "font", "size", "motion"]
    // ---- motion: one look for panels and windows ---------------------------------------------------
    SettingGroup {
        title: "Motion"
        SettingRow {
            label: "Animations"
            hint: Config.appearance.motion === "reduced" ? "Short fades only; nothing slides, scales or bounces"
                : Config.appearance.motion === "off" ? "Everything appears at once" : "The look below, as it is"
            ConfigChoice { section: "appearance"; key: "motion"; values: ["full", "reduced", "off"]; labels: ["Full", "Reduced", "Off"] }
        }
        SettingRow {
            label: "Window motion"
            saves: ["theme.motion"]
            hint: Theme.moves ? "How windows and workspaces move. Picking a motion look below sets it too" : "Waiting for Animations on Full"
            Choice {
                readonly property var values: ["instant", "crisp", "snappy", "ease", "spring", "slam", "fade", "minimal"]
                options: ["Instant", "Crisp", "Snappy", "Ease", "Spring", "Slam", "Fade", "Minimal"]
                index: values.indexOf(Theme.windowMotion)
                onPicked: i => page.adjust("motion", values[i] === Theme.m.hypr ? undefined : values[i])
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.margins: 16
            Layout.bottomMargin: 0
            text: Theme.moves ? "How panels, menus, toggles and windows move. Point at a look to play it."
                              : "How panels, menus, toggles and windows move. The looks play and apply with Animations on Full."
            color: Theme.subtext
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.margins: 12
            columns: Math.max(2, Math.floor((width + columnSpacing) / (190 + columnSpacing)))
            columnSpacing: 14
            rowSpacing: 16
            Repeater {
                model: Theme.lookIds
                MotionPreview {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    spec: Theme.look(modelData)
                    label: spec.name
                    about: spec.about
                    chosen: (page.a.motionStyle ?? "theme") === modelData
                    onPicked: { Config.set("appearance", "motionStyle", modelData); page.adjust("motion", undefined) }
                }
            }
        }
    }

    ResetGroup {   // the bar's and dock's places are kept with the adjustments, so only this page's go
        sections: ["appearance"]
        keys: ["mode", "desktopMode", "appMode", "wallpaper", "wallpaperColours", "fontScale", "motion", "motionStyle"]
        adjustments: page.lookKeys
    }
}
