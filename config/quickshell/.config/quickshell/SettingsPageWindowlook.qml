import QtQuick
import QtQuick.Layouts
import "WindowFrames.js" as Frames

// Window Look: the focused window's border, title bars, and how windows you're not using look.
// The border's style, angle and turning are Config.windows (ThemeSync sends them to Hyprland with the theme;
// WindowFrames.js gives the colours, so the previews here are the frames you get). Its width is an adjustment
// of the theme, as on Appearance. Title bars come from the hyprbars plugin (hypr/modules/plugins.lua) in the
// theme's colours. Opacity and dimming are Config.windows (hypr/modules/windows.lua). Corners stay on
// Theme because they shape panels and menus too.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var w: Config.windows
    readonly property var hypr: Theme.current.hypr
    readonly property var base: Themes.get(Config.appearance.theme)   // the theme as shipped
    function hex(c) { return "#" + c.toString().slice(1, 7) }
    function framesOf(style) {
        return Frames.colours(style === "theme" ? (page.hypr.frame ?? "accent") : style,
            { accent: hex(Theme.accent), accent2: hex(Theme.accent2), text: hex(Theme.text), light: Theme.light,
              own: page.hypr.active, custom: page.w.borderColors })
    }
    readonly property string picked: w.border === "theme" ? hypr.frame ?? "accent" : w.border
    readonly property var current: framesOf(w.border)
    readonly property bool several: current.length > 1   // angle and turning only mean something for these

    // A small window in the frame a style gives: drawn the way Hyprland draws it (a linear gradient at the angle;
    // neon with its glow)
    component FramePreview: Canvas {
        id: fp
        property var colours: []
        property real angle: 45
        property bool glow: false
        property real line: 2.5   // the frame's width
        property bool strip: true // a hint of a title in it
        property real radius: Math.min(Theme.current.hypr.rounding ?? 8, 10)
        readonly property real inset: 7   // room for the glow
        width: 76; height: 54
        onColoursChanged: requestPaint()
        onAngleChanged: requestPaint()
        onGlowChanged: requestPaint()
        onRadiusChanged: requestPaint()
        onLineChanged: requestPaint()
        onWidthChanged: requestPaint()
        Connections { target: Theme; function onCurrentChanged() { fp.requestPaint() } }
        onPaint: {
            const ctx = getContext("2d"), x = inset, y = inset, w = width - 2 * inset, h = height - 2 * inset
            ctx.reset()
            // Hyprland's angle turns the gradient clockwise from left-to-right (0° left to right, 90° top to bottom)
            const a = angle * Math.PI / 180, cx = width / 2, cy = height / 2, r = (Math.abs(w * Math.cos(a)) + Math.abs(h * Math.sin(a))) / 2
            const g = ctx.createLinearGradient(cx - r * Math.cos(a), cy - r * Math.sin(a), cx + r * Math.cos(a), cy + r * Math.sin(a))
            const cs = colours.length ? colours : ["808080ff"]
            cs.forEach((c, i) => g.addColorStop(cs.length === 1 ? 0 : i / (cs.length - 1), "#" + String(c).slice(0, 6)))
            if (cs.length === 1) g.addColorStop(1, "#" + String(cs[0]).slice(0, 6))
            ctx.fillStyle = g
            if (glow) { ctx.shadowColor = "#" + String(cs[0]).slice(0, 6); ctx.shadowBlur = 9 }
            ctx.beginPath(); ctx.roundedRect(x, y, w, h, radius, radius); ctx.fill()
            ctx.shadowBlur = 0
            // the window: a title strip on its surface
            const b = line, ir = Math.max(0, radius - b)
            ctx.fillStyle = Theme.surfaceColor
            ctx.beginPath(); ctx.roundedRect(x + b, y + b, w - 2 * b, h - 2 * b, ir, ir); ctx.fill()
            ctx.fillStyle = Theme.raised
            if (strip) ctx.fillRect(x + b + 5, y + b + 5, (w - 2 * b) * 0.45, 3)
        }
    }

    // two windows with everything on this page: the one you're using, and one you're not
    DeskPicture {
        id: scene
        readonly property real s: width / 1000   // drawn as on a screen 1000 px wide, so gaps and frames read
        readonly property real out: page.hypr.gapsOut * s
        readonly property real half: page.hypr.gapsIn * s
        readonly property real corner: (page.hypr.rounding ?? 8) * s
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        Layout.maximumWidth: 640
        implicitHeight: width * 0.42
        shade: 0.1
        Accessible.role: Accessible.Graphic
        Accessible.name: "Preview: the window you're using on the left, another on the right"
        component Body: Column {   // a title bar's buttons, and lines of text
            property bool bar: page.w.titleBars
            spacing: 6
            Row {
                visible: parent.bar
                x: page.w.titleButtons === "left" ? 0 : parent.width - width
                spacing: 4
                Repeater { model: 3; Rectangle { required property int index; width: 7; height: 7; radius: 3.5; color: page.w.titleStyle === "dots" ? ["#ff5f57", "#28c840", "#febc2e"][index] : Theme.subtext } }   // palette: plugins.lua's dots
            }
            Repeater { model: [0.55, 0.8, 0.7, 0.4]; Rectangle { required property real modelData; width: parent.width * modelData; height: 4; radius: 2; color: Theme.muted; opacity: 0.6 } }
        }
        FramePreview {   // its canvas is `inset` larger on every side, for the glow
            id: used
            x: scene.out - inset; y: scene.out - inset
            width: (scene.width - 2 * scene.out) / 2 - scene.half + 2 * inset; height: scene.height - 2 * scene.out + 2 * inset
            colours: page.current; angle: page.w.borderAngle; glow: page.picked === "neon"
            radius: scene.corner; line: page.hypr.border; strip: false
            Body { anchors { fill: parent; margins: used.inset + 12 } }
        }
        Rectangle {
            x: scene.width / 2 + scene.half; y: scene.out
            width: scene.width / 2 - scene.half - scene.out; height: scene.height - 2 * scene.out
            radius: scene.corner
            opacity: page.w.inactiveOpacity
            color: Theme.surfaceColor
            border { width: page.hypr.border; color: Theme.strokeStrong }
            Body { anchors { fill: parent; margins: 12 } }
            Rectangle { anchors.fill: parent; radius: parent.radius; color: "black"; opacity: page.w.dimInactive ? page.w.dimStrength : 0; Behavior on opacity { NumberAnimation { duration: Theme.anim } } }
        }
    }

    SettingGroup {
        title: "Space around windows"
        SettingRow {
            label: "Gaps"
            hint: (gaps.index < 0 ? "Your own: " : "") + page.hypr.gapsIn * 2 + " px between windows, " + page.hypr.gapsOut + " px at the screen's edge"
            saves: ["theme.gapsIn", "theme.gapsOut"]
            Choice {
                id: gaps
                readonly property var sets: [[0, 0], [3, 6], [6, 12], [12, 24]]
                accessibleName: "Gaps"
                options: ["None", "Small", "Medium", "Large"]
                index: sets.findIndex(g => g[0] === page.hypr.gapsIn && g[1] === page.hypr.gapsOut)
                onPicked: i => { Themes.adjust("gapsIn", sets[i][0]); Themes.adjust("gapsOut", sets[i][1]) }
            }
        }
        AdjustSlider { label: "Between windows"; hint: "On each side of a window"; key: "gapsIn"; value: page.hypr.gapsIn; from: 0; to: 24; unit: " px" }
        AdjustSlider { label: "At the screen's edge"; key: "gapsOut"; value: page.hypr.gapsOut; from: 0; to: 48; unit: " px" }
    }

    SettingGroup {
        title: "Border of the window you're using"
        Flow {
            id: styles
            Layout.fillWidth: true
            Layout.margins: 12
            spacing: 6
            Repeater {
                model: Frames.styles.slice(1)   // the first is "theme", what an unset option holds
                Rectangle {
                    id: tile
                    required property string modelData
                    required property int index
                    readonly property bool chosen: page.picked === modelData
                    width: 80; height: 82
                    radius: Theme.radiusSmall
                    color: tileArea.containsMouse || tileArea.activeFocus ? Theme.fillHover : "transparent"
                    border { color: chosen ? Theme.text : "transparent"; width: chosen ? 2 : 0 }
                    FramePreview {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 4 }
                        colours: page.framesOf(tile.modelData)
                        angle: page.w.borderAngle
                        glow: tile.modelData === "neon"
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                        text: Frames.names[tile.index + 1]
                        color: tile.chosen ? Theme.text : Theme.subtext
                        font { family: Theme.font; pixelSize: Theme.fontCaption; weight: tile.chosen ? Font.DemiBold : Font.Normal }
                    }
                    MouseArea {
                        id: tileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        activeFocusOnTab: true
                        cursorShape: Qt.PointingHandCursor
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: "Border " + Frames.names[tile.index + 1]
                        Accessible.checked: tile.chosen
                        Keys.onSpacePressed: Config.set("windows", "border", tile.modelData)
                        Keys.onReturnPressed: Config.set("windows", "border", tile.modelData)
                        onClicked: Config.set("windows", "border", tile.modelData)
                    }
                }
            }
        }
        SettingRow {
            visible: page.w.border === "custom"
            label: "Your colours"
            hint: "Two or three, as #hex. Leave the third empty for two"
            Repeater {
                model: 3
                Row {
                    id: slot
                    required property int index
                    readonly property string value: Array.from(page.w.borderColors ?? [])[index] ?? ""
                    spacing: 4
                    Rectangle {
                        width: 20; height: 20; radius: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: Frames.hexOk(slot.value) ? slot.value : "transparent"
                        border { color: Theme.stroke; width: 1 }
                    }
                    TextField {
                        width: 84
                        placeholder: slot.index === 2 ? "optional" : "#hex"
                        accessibleName: "Border colour " + (slot.index + 1)
                        text: slot.value
                        invalid: text !== "" && !Frames.hexOk(page.cleanHex(text))
                        onAccepted: page.setColour(slot.index, text)
                    }
                }
            }
        }
        SettingRow {
            visible: page.several
            label: "Angle"
            hint: "Which way the colours run across the frame"
            ConfigSlider { section: "windows"; key: "borderAngle"; from: 0; to: 345; step: 15; format: v => Math.round(v) + "°" }
        }
        SettingRow {
            visible: page.several
            label: "Turn the colours"
            hint: page.w.borderAnimate && Theme.motionLevel !== "full" ? "Waiting for animations on Full (Theme > Motion); it stands still until then"
                : "Slowly, around the frame. Only with animations on Full, and never in the Silent power mode"
            ConfigToggle { section: "windows"; key: "borderAnimate" }
        }
        SettingRow {
            visible: page.several && page.w.borderAnimate
            label: "Speed"
            ConfigSlider { section: "windows"; key: "rainbowSpeed"; from: 1; to: 10; step: 1; format: v => v <= 3 ? "Slow" : v >= 8 ? "Fast" : "Medium" }
        }
        SettingRow {
            visible: page.several && page.w.borderAnimate
            label: "Keep turning on battery"
            hint: "A turning border redraws the screen all the time, which costs battery"
            ConfigToggle { section: "windows"; key: "rainbowOnBattery" }
        }
        SettingRow {
            label: "Width"
            ThemeChoice { key: "border"; own: page.hypr.border; values: [0, 1, 2, 3, 4, 6]; labels: ["None", "1 px", "2 px", "3 px", "4 px", "6 px"] }
        }
    }
    function cleanHex(t) {
        let h = String(t).trim().replace(/^#/, "")
        if (/^[0-9a-fA-F]{3}$/.test(h)) h = h.split("").map(ch => ch + ch).join("")
        return "#" + h.toLowerCase()
    }
    // a bad value is refused (the field stays red), never saved; an empty third slot leaves two colours
    function setColour(i, text) {
        const list = Array.from(page.w.borderColors ?? []).filter(Frames.hexOk).slice(0, 3)
        const t = String(text).trim()
        if (t === "") { if (i === 2 && list.length > 2) Config.set("windows", "borderColors", list.slice(0, 2)); return }
        const c = cleanHex(t)
        if (!Frames.hexOk(c)) return
        while (list.length < i) list.push(list[list.length - 1] ?? page.hex(Theme.accent))
        list[i] = c
        Config.set("windows", "borderColors", list)
    }

    SettingGroup {
        title: "Title bars"
        SettingRow {
            label: "Title bars on apps without buttons"
            hint: "Minimise, maximise, close and ⋯ (the window menu, also Super+Z). Apps that draw their own, like Chrome, Firefox and GNOME apps, keep theirs"
            ConfigToggle { section: "windows"; key: "titleBars" }
        }
        // each style drawn as plugins.lua draws it: the theme's type and colours, at the size, fill and sides picked below
        GridLayout {
            visible: page.w.titleBars
            Layout.fillWidth: true
            Layout.margins: 12
            columns: width >= 560 ? 2 : 1
            columnSpacing: 12
            rowSpacing: 12
            Repeater {
                model: page.titleStyles
                TitleBarPreview {
                    required property var modelData
                    spec: modelData
                    Layout.fillWidth: true
                }
            }
        }
        SettingRow {
            visible: page.w.titleBars
            label: "Background"
            hint: ({ solid: "The colour of the desktop's panels", tint: "A touch of the accent",
                     glass: "The desktop blurred behind it. Uses the graphics chip more than the others" })[page.w.titleFill] ?? ""
            ConfigChoice { section: "windows"; key: "titleFill"; values: ["solid", "tint", "glass"]; labels: ["Solid", "Tinted", "Glass"] }
        }
        SettingRow {
            visible: page.w.titleBars
            label: "Size"
            ConfigChoice { section: "windows"; key: "titleBarSize"; own: "medium"; values: ["small", "medium", "large"]; labels: ["Small", "Medium", "Large"] }
        }
        SettingRow {
            visible: page.w.titleBars
            label: "Buttons"
            hint: "Close sits nearest the edge"
            ConfigChoice { section: "windows"; key: "titleButtons"; values: ["left", "right"]; labels: ["Left", "Right"] }
        }
        SettingRow {
            label: "Maximise button"
            hint: "Tile / float: a floating window tiles beside the others, a tiled one floats back where it was. F11 makes a window fullscreen. Apps' own buttons do the same"
            ConfigChoice { section: "windows"; key: "maxButton"; values: ["float", "fill"]; labels: ["Tile / float", "Fill the screen"] }
        }
        SettingRow {
            visible: page.w.titleBars
            label: "Title"
            ConfigChoice { section: "windows"; key: "titleAlign"; values: ["left", "center", "off"]; labels: ["Left", "Centre", "Hidden"] }
        }
    }

    SettingGroup {
        title: "Shadow and blur"
        SettingRow {
            label: "Window shadow"
            saves: ["theme.shadow"]
            Choice {
                readonly property var values: ["none", "soft", "paper", "hard"]
                options: ["None", "Soft", "Paper", "Hard"]
                index: values.indexOf(page.hypr.shadow)
                onPicked: i => Themes.adjust("shadow", values[i] === page.base.hypr.shadow ? undefined : values[i])
            }
        }
        SettingRow {
            label: "Blur behind windows"
            saves: ["theme.blur"]
            hint: "Translucent apps show a blurred desktop"
            Toggle { checked: page.hypr.blur; onToggled: c => Themes.adjust("blur", c === page.base.hypr.blur ? undefined : c) }
        }
        SettingRow {
            visible: page.hypr.blur
            label: "Blur strength"
            hint: "The stronger it is, the more the graphics chip works each time something moves"
            ConfigChoice { section: "appearance"; key: "blurStrength"; values: ["light", "medium", "strong"]; labels: ["Light", "Medium", "Strong"] }
        }
    }

    SettingGroup {
        title: "Windows you're not using"
        SettingRow {
            label: "Opacity"
            ConfigSlider { section: "windows"; key: "inactiveOpacity"; from: 0.6; to: 1; step: 0.01; format: v => Math.round(v * 100) + "%" }
        }
        SettingRow {
            label: "Dim them"
            ConfigToggle { section: "windows"; key: "dimInactive" }
        }
        SettingRow {
            visible: Config.windows.dimInactive
            label: "How much"
            ConfigSlider { section: "windows"; key: "dimStrength"; from: 0.05; to: 0.6; step: 0.01; format: v => Math.round(v * 100) + "%" }
        }
    }

    // plugins.lua STYLES
    readonly property var titleStyles: [
        { id: "soft",  name: "Soft",  about: "Signs on round plates", size: 20, gap: 7, disc: 0.12 },
        { id: "lines", name: "Lines", about: "Signs only", size: 20, gap: 9, disc: 0 },
        { id: "quiet", name: "Quiet", about: "Signs while the pointer is on the bar", size: 20, gap: 9, disc: 0, hover: true },
        { id: "dots",  name: "Dots",  about: "Red, green and amber; signs on hover", size: 14, gap: 8, colours: ["#ff5f57", "#28c840", "#febc2e", "#8e8e93"] }]   // palette: plugins.lua's dots

    component TitleBarPreview: Rectangle {
        id: tb
        property var spec
        readonly property bool chosen: page.w.titleStyle === spec.id
        readonly property int barH: ({ small: 28, medium: 32, large: 38 })[page.w.titleBarSize] ?? Math.round(32 * Math.sqrt(Theme.density))
        readonly property bool buttonsLeft: page.w.titleButtons === "left"
        readonly property real room: 12 + 4 * (spec.size + spec.gap)
        function pick() { Config.set("windows", "titleStyle", spec.id) }
        implicitHeight: win.height + caption.implicitHeight + 26
        radius: Theme.radiusSmall
        color: tbArea.containsMouse ? Theme.fillHover : "transparent"
        border { color: chosen ? Theme.accent : Theme.stroke; width: chosen ? 2 : 1 }
        activeFocusOnTab: true
        Accessible.role: Accessible.RadioButton
        Accessible.name: "Title bar style " + spec.name
        Accessible.checked: chosen
        Accessible.onPressAction: pick()
        Keys.onSpacePressed: pick()
        Keys.onReturnPressed: pick()
        FocusRing {}
        Rectangle {   // the top of a window
            id: win
            x: 10; y: 10
            width: parent.width - 20
            height: tb.barH + 26
            radius: Math.min(Theme.current.hypr.rounding ?? 0, 12)
            color: Theme.base
            border { color: Theme.stroke; width: 1 }
            Rectangle {
                x: 1; y: 1
                width: parent.width - 2; height: tb.barH
                topLeftRadius: win.radius - 1; topRightRadius: win.radius - 1
                color: page.w.titleFill === "tint" ? Qt.tint(Theme.surfaceColor, Qt.alpha(Theme.accent, 0.16))
                     : page.w.titleFill === "glass" ? Qt.alpha(Theme.surfaceColor, 0.65) : Theme.surfaceColor
                Text {
                    visible: page.w.titleAlign !== "off"
                    x: page.w.titleAlign === "left" ? (tb.buttonsLeft ? tb.room : 12) : (parent.width - width) / 2
                    width: Math.min(implicitWidth, parent.width - (page.w.titleAlign === "left" ? tb.room + 12 : 2 * tb.room))
                    anchors.verticalCenter: parent.verticalCenter
                    text: "~/projects"
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: tb.barH <= 28 ? 10 : tb.barH <= 34 ? 11 : 12; weight: Font.DemiBold }
                }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: tb.buttonsLeft ? 12 : parent.width - width - 12
                    layoutDirection: tb.buttonsLeft ? Qt.LeftToRight : Qt.RightToLeft
                    spacing: tb.spec.gap
                    opacity: tb.spec.hover && !tbArea.containsMouse ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                    Repeater {
                        model: ["\u{F0156}", "\u{F05AF}", "\u{F05B0}", "\u{F01D8}"]
                        Rectangle {
                            required property string modelData
                            required property int index
                            width: tb.spec.size; height: width; radius: width / 2
                            color: tb.spec.colours ? tb.spec.colours[index] : Qt.alpha(Theme.text, tb.spec.disc)
                            Text {
                                visible: !tb.spec.colours || tbArea.containsMouse
                                anchors.centerIn: parent
                                text: parent.modelData
                                color: tb.spec.colours ? "#1e1e1e" : Theme.text   // palette
                                font { family: Theme.iconFont; pixelSize: Math.round(tb.spec.size * 0.62) }
                            }
                        }
                    }
                }
            }
        }
        Text {
            id: caption
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10; bottomMargin: 7 }
            text: tb.spec.name + "  ·  " + tb.spec.about
            color: tb.chosen ? Theme.text : Theme.subtext
            elide: Text.ElideRight
            font { family: Theme.font; pixelSize: Theme.fontCaption; weight: tb.chosen ? Font.DemiBold : Font.Normal }
        }
        MouseArea { id: tbArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tb.pick() }
    }

    ResetGroup {
        sections: ["windows"]
        adjustments: ["gapsIn", "gapsOut", "border", "shadow", "blur"]
        keys: ["inactiveOpacity", "dimInactive", "dimStrength", "titleBars", "titleStyle", "titleFill", "titleBarSize", "titleButtons", "maxButton", "titleAlign",
               "border", "borderAngle", "borderColors", "borderAnimate", "rainbowSpeed", "rainbowOnBattery"]
    }
}
