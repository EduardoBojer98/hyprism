import QtQuick
import QtQuick.Layouts

// Appearance: the desktop's one look (Lumen, Themes.qml) and your changes to it: light or dark, colours, shape,
// text and window motion. Changes are saved in Config.appearance.custom and apply everywhere at once; each
// control's first choice is the default.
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

    // the default colour first (marked), then the palette; picking the first goes back to the default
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
                Text { visible: sw.index === 0; anchors.centerIn: parent; text: "\u{F0674}"; color: Themes.textOn(sw.modelData, page.base.colour); font { family: Theme.iconFont; pixelSize: Theme.glyphXs } }
                MouseArea { id: swArea; Accessible.role: Accessible.Button; Accessible.name: sws.name + " " + (sw.index === 0 ? "default" : sw.modelData); anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.adjust(sws.key, sw.index === 0 ? undefined : sw.modelData) }
                ToolTipText { shown: swArea.containsMouse; text: sw.index === 0 ? "Default (" + sws.own + ")" : sw.modelData }
            }
        }
    }
    function hex(t) {
        let h = String(t).trim().replace(/^#/, "")
        if (/^[0-9a-fA-F]{3}$/.test(h)) h = h.split("").map(ch => ch + ch).join("")
        return /^[0-9a-fA-F]{6}$/.test(h) ? "#" + h.toLowerCase() : ""
    }

    SettingGroup {
        title: "Mode"
        SettingRow {
            label: "Light or dark"
            hint: page.a.mode === "theme" ? "Dark by default; the light version is there too. Everything follows: the island, its pills, the dock, panels, apps and the terminal"
                : page.a.mode === "mixed" ? "The desktop in one version, apps in the other, as Windows' Custom mode does"
                : page.a.mode === "wallpaper" ? (WallpaperColours.bright < 0 ? "Works with a picture of your own; with the default picture it stays dark"
                    : "Your wallpaper is " + (Theme.light ? "bright, so the light" : "dark, so the dark") + " version shows; it changes with the picture")
                : "The " + page.a.mode + " version; windows, apps, terminal and wallpaper follow"
            ConfigChoice { section: "appearance"; key: "mode"; values: ["theme", "light", "dark", "wallpaper", "mixed"]; labels: ["Default", "Light", "Dark", "Wallpaper", "Mixed"] }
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
        AdjustSlider { label: "Gaps between windows"; key: "gapsIn"; value: page.r.hypr.gapsIn; from: 0; to: 24; unit: " px" }
        AdjustSlider { label: "Gaps at the screen edge"; key: "gapsOut"; value: page.r.hypr.gapsOut; from: 0; to: 48; unit: " px" }
        AdjustSlider { label: "Window frame"; hint: "0 hides it"; key: "border"; value: page.r.hypr.border; from: 0; to: 6; unit: " px" }
    }

    SettingGroup {
        title: "Text"
        SettingRow {
            label: "Font"
            hint: "Default: " + page.base.font.ui
            Dropdown { width: 200; options: page.fonts; current: page.r.font.ui; onPicked: v => page.adjust("font", v === page.base.font.ui ? undefined : v) }
        }
        AdjustSlider { label: "Text size"; hint: "Body text in the shell; the rest scales from it"; key: "size"; value: page.r.font.size; from: 11; to: 18; unit: " px" }
        SettingRow {
            label: "Scale all text"
            hint: "On top of the text size, on every screen"
            ConfigSlider { section: "appearance"; key: "fontScale"; from: 0.85; to: 1.25; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
    }

    SettingGroup {
        title: "Windows"
        SettingRow {
            label: "Window motion"
            hint: page.a.motionStyle === "theme" ? "How windows and workspaces move" : "Used when Motion below is the default (it is " + Theme.m.name + " now)"
            Choice {
                readonly property var values: ["instant", "crisp", "snappy", "ease", "spring", "slam", "fade"]
                options: ["Instant", "Crisp", "Snappy", "Ease", "Spring", "Slam", "Fade"]
                index: values.indexOf(page.r.hypr.motion)
                onPicked: i => page.adjust("motion", values[i] === page.base.hypr.motion ? undefined : values[i])
            }
        }
        SettingRow {
            label: "Window shadow"
            Choice {
                readonly property var values: ["none", "soft", "paper", "hard"]
                options: ["None", "Soft", "Paper", "Hard"]
                index: values.indexOf(page.r.hypr.shadow)
                onPicked: i => page.adjust("shadow", values[i] === page.base.hypr.shadow ? undefined : values[i])
            }
        }
        SettingRow {
            label: "Blur behind windows"
            hint: "Translucent apps show a blurred desktop"
            Toggle { checked: page.r.hypr.blur; onToggled: c => page.adjust("blur", c === page.base.hypr.blur ? undefined : c) }
        }
    }

    // ---- motion: one look for panels and windows ---------------------------------------------------
    SettingGroup {
        title: "Motion"
        SettingRow {
            label: "Animations"
            hint: Config.appearance.motion === "reduced" ? "Short fades only; nothing slides, scales or bounces"
                : Config.appearance.motion === "off" ? "Everything appears at once" : "The look below, as it is"
            ConfigChoice { section: "appearance"; key: "motion"; values: ["full", "reduced", "off"]; labels: ["Full", "Reduced", "Off"] }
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
                    onPicked: Config.set("appearance", "motionStyle", modelData)
                }
            }
        }
    }

    // a slider for one numeric adjustment; letting go on the default value removes the override
    component AdjustSlider: SettingRow {
        id: as
        property string key
        property real value
        property real from: 0
        property real to: 10
        property string unit: ""
        Row {
            spacing: 10
            Slider {
                width: 170; height: 22
                anchors.verticalCenter: parent.verticalCenter
                value: (as.value - as.from) / (as.to - as.from)
                onMoved: v => {
                    const n = Math.round(as.from + v * (as.to - as.from))
                    const orig = ({ radius: page.base.shape.radius, gapsIn: page.base.hypr.gapsIn, gapsOut: page.base.hypr.gapsOut,
                                    border: page.base.hypr.border, barSize: page.base.bar.size, size: page.base.font.size })[as.key]
                    if (n !== as.value) page.adjust(as.key, n === orig ? undefined : n)
                }
            }
            Text {
                width: 44
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(as.value) + as.unit
                color: Theme.subtext
                horizontalAlignment: Text.AlignRight
                font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } }
            }
        }
    }
}
