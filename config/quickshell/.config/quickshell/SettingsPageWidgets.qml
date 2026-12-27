import Quickshell
import QtQuick
import QtQuick.Layouts
import "WidgetGrid.js" as Grid

// Widgets: the panel itself (Config.widgets.items), live, is the editor. Drag a widget to move it, drag its corner to resize it, click it to see its
// sizes beside it; under that every other widget, to search and add. Then ready-made panels, where the panel is and what
// opens it, and each widget's own settings (SettingsPageWidgetsOptions).
ColumnLayout {
    id: page
    spacing: 20

    readonly property bool wide: width >= 620
    readonly property var screens: Quickshell.screens.filter(s => Machine.realScreen(s.name))
    // groups with settings of their own further down, by widget
    readonly property var ownGroup: ({ apps: "Apps", habits: "Habits", countdown: "Countdown", worldclock: "World clock", photos: "Folders", files: "Folders", clock: "Clock and timer", timer: "Clock and timer", weather: "Weather and calendar", calendar: "Weather and calendar" })
    readonly property string pick: board.picked !== "" && Widgets.saved.some(k => Grid.idOf(k) === board.picked) ? board.picked : ""
    property string query: ""
    readonly property var found: Widgets.unused.filter(id => { const w = Widgets.all[id]; return query.trim().toLowerCase().split(/\s+/).every(q => (w.name + " " + w.about + " " + w.group).toLowerCase().includes(q)) })
    // the panel's button on the bar (the shared layout) and on the dock
    readonly property string barPlace: ["start", "center", "end"].find(k => Array.from(Theme.barLayout[k]).some(id => BarItems.base(id) === "widgets")) ?? ""
    readonly property bool inDock: Config.dock.widgets.includes("widgets")
    function barButton(on) {
        if (on) { Theme.setLayout({ start: Array.from(Theme.barLayout.start).concat(["widgets"]) }); return }
        const l = {}
        l[barPlace] = Array.from(Theme.barLayout[barPlace]).filter(id => BarItems.base(id) !== "widgets")
        Theme.setLayout(l)
    }

    GridLayout {
        id: editor
        Layout.fillWidth: true
        columns: page.wide ? 2 : 1
        columnSpacing: 20; rowSpacing: 20

        // ---- the panel
        Rectangle {
            id: stage
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: !page.wide
            Layout.preferredWidth: page.wide ? Math.round((page.width - 20) * 0.54) : -1
            readonly property int pad: Theme.spaceL
            // stays in view while the longer list beside it scrolls: its top, or its bottom when it is taller than the page
            transform: Translate { y: page.wide ? Math.max(0, Math.min(editor.height - stage.height, SettingsApp.scrolled - Math.max(0, stage.height - SettingsApp.pageHeight + Theme.spaceL))) : 0 }
            readonly property real shrink: Math.min(1, (width - pad * 2) / Math.max(1, board.width))
            implicitHeight: board.y + board.height * shrink + pad
            radius: Theme.radiusPanel
            color: Theme.fill
            border { color: Theme.stroke; width: 1 }
            Behavior on implicitHeight { enabled: Theme.moves; NumberAnimation { duration: Theme.anim; easing.type: Theme.easing } }
            MouseArea { anchors.fill: parent; onClicked: board.picked = ""; Accessible.ignored: true }
            WidgetLabel {
                id: lead
                x: stage.pad; y: Theme.spaceM; width: stage.width - stage.pad * 2
                look: "caption"; wrapMode: Text.Wrap
                text: Widgets.saved.length ? "Drag to move. Drag a corner to resize. Click for more." : "Nothing here yet. Add a widget, or start from a ready-made panel."
            }
            WidgetBoard {
                id: board
                y: lead.y + lead.height + Theme.spaceM
                x: (stage.width - width * stage.shrink) / 2
                scale: stage.shrink
                transformOrigin: Item.TopLeft
                editing: true
                picks: true
                live: SettingsApp.open
                onPickedChanged: if (picked !== "" && held === null && page.wide && SettingsApp.scrolled > chosen.height) SettingsApp.scrollPage("top")   // its sizes are up there
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 20

            // ---- the picked one
            Rectangle {
                Layout.fillWidth: true
                visible: page.pick !== ""
                readonly property var info: Widgets.all[page.pick] ?? ({ name: "", about: "", glyph: "", tone: Theme.accent, sizes: [] })
                id: chosen
                implicitHeight: about.implicitHeight + Theme.spaceL * 2
                radius: Theme.radius
                color: Qt.alpha(info.tone, 0.12)
                border { color: Qt.alpha(info.tone, 0.5); width: 1 }
                ColumnLayout {
                    id: about
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceL }
                    spacing: Theme.spaceM
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceM
                        Sign { glyph: chosen.info.glyph; tone: chosen.info.tone }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            WidgetLabel { Layout.fillWidth: true; look: "title"; text: chosen.info.name }
                            WidgetLabel { Layout.fillWidth: true; look: "caption"; text: chosen.info.about; wrapMode: Text.Wrap }
                        }
                    }
                    WidgetSizes { Layout.fillWidth: true; visible: chosen.info.sizes.length > 1; widget: page.pick || "weather" }
                    Flow {
                        Layout.fillWidth: true
                        spacing: Theme.spaceS
                        PillButton { visible: page.ownGroup[page.pick] !== undefined; text: "Its settings"; onClicked: SettingsApp.scrollPage(page.ownGroup[page.pick]) }
                        PillButton { text: "Remove"; onClicked: { const id = page.pick; board.picked = ""; Widgets.remove(id) } }
                    }
                }
            }

            // ---- the others
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spaceS
                WidgetLabel { Layout.leftMargin: 4; color: Theme.subtext; font { pixelSize: Theme.fontLabel; weight: Font.DemiBold } text: Widgets.unused.length ? "Add a widget" : "Every widget is on the panel" }
                TextField { visible: Widgets.unused.length > 0; Layout.fillWidth: true; placeholder: "Search " + Widgets.unused.length + " widgets"; onTextChanged: page.query = text }
                WidgetLabel { visible: Widgets.unused.length > 0 && page.found.length === 0; Layout.leftMargin: 4; look: "caption"; text: "No widget matches" }
                Repeater {
                    model: Widgets.groups.filter(g => page.found.some(id => Widgets.all[id].group === g))
                    ColumnLayout {
                        id: kind
                        required property string modelData
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs
                        WidgetLabel { Layout.leftMargin: 4; Layout.topMargin: Theme.spaceXs; look: "caption"; text: kind.modelData }
                        Repeater {
                            model: page.found.filter(id => Widgets.all[id].group === kind.modelData)
                            WidgetRow {
                                id: row
                                required property string modelData
                                readonly property var info: Widgets.all[modelData]
                                Layout.fillWidth: true
                                implicitHeight: said.implicitHeight + Theme.spaceM * 2
                                radius: Theme.radius
                                color: lit ? Theme.fillHover : Theme.fill
                                label: "Add " + info.name
                                onClicked: Widgets.add(modelData)
                                Sign { id: sign; x: Theme.spaceM; anchors.verticalCenter: parent.verticalCenter; glyph: row.info.glyph; tone: row.info.tone }
                                Column {
                                    id: said
                                    anchors { left: sign.right; right: plus.left; leftMargin: Theme.spaceM; rightMargin: Theme.spaceS; verticalCenter: parent.verticalCenter }
                                    WidgetLabel { width: parent.width; text: row.info.name; font.weight: Font.DemiBold }
                                    WidgetLabel { width: parent.width; look: "caption"; text: row.info.about; wrapMode: Text.Wrap }
                                }
                                Text { id: plus; anchors { right: parent.right; rightMargin: Theme.spaceM; verticalCenter: parent.verticalCenter } text: "\u{F0415}"; color: row.lit ? Theme.accent : Theme.subtext; font { family: Theme.iconFont; pixelSize: Theme.glyphL } }
                            }
                        }
                    }
                }
            }
        }
    }
    component Sign: Rectangle {   // a widget's sign on its colour
        property string glyph
        property color tone
        implicitWidth: 40; implicitHeight: 40; radius: Theme.radius === 0 ? 0 : 12
        color: Qt.alpha(tone, 0.24)
        Text { anchors.centerIn: parent; text: parent.glyph; color: parent.tone; font { family: Theme.iconFont; pixelSize: Theme.iconMedium } }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceS
        WidgetLabel { Layout.leftMargin: 4; color: Theme.subtext; font { pixelSize: Theme.fontLabel; weight: Font.DemiBold } text: "Ready-made panels" }
        RowLayout {
            Layout.fillWidth: true
            uniformCellSizes: true
            spacing: Theme.spaceM
            Repeater { model: Widgets.sets; WidgetSet { Layout.fillWidth: true } }
        }
        WidgetLabel { Layout.leftMargin: 4; Layout.fillWidth: true; look: "caption"; wrapMode: Text.Wrap; text: "One of these takes the place of what is on the panel now. Undo brings yours back." }
    }

    SettingGroup {
        title: "Panel"
        SettingRow {
            label: "Place"
            hint: Widgets.pinned ? "Always there, behind your windows. The bar, the dock or the key bring it over them" : "Slides in over your windows when you open it"
            ConfigChoice { section: "widgets"; key: "place"; values: ["panel", "desktop"]; labels: ["Side panel", "On the desktop"] }
        }
        SettingRow {
            saves: ["widgets.screen"]
            visible: Widgets.pinned && page.screens.length > 1
            label: "Screen"
            hint: Widgets.everywhere ? "The same widgets on every screen" : "Opened on another one, it slides in there as a side panel"
            Dropdown {
                width: 220
                accessibleName: "Screen with the widgets"
                options: ["All screens"].concat(page.screens.map(s => s.name))
                current: Widgets.everywhere ? "All screens" : Widgets.home?.name ?? ""
                onPicked: v => Config.set("widgets", "screen", v === "All screens" ? "all" : Displays.keyForName(v))
            }
        }
        SettingRow {
            label: "Side of the screen"
            ConfigChoice { section: "widgets"; key: "side"; values: ["left", "right"]; labels: ["Left", "Right"] }
        }
        SettingRow {
            saves: ["widgets.cell"]
            label: "Size"
            hint: "One cell of the four columns is " + Config.widgets.cell + " px wide"
            PresetSlider {
                values: [84, 100, 124]
                options: ["Small", "Medium", "Large"]
                from: 80; to: 140
                value: Config.widgets.cell
                unit: "px"
                accessibleName: "Widget size"
                onPicked: v => Config.set("widgets", "cell", Math.round(v))
            }
        }
    }

    SettingGroup {
        title: "Open it with"
        SettingRow {
            label: "A key"
            hint: "Super+D, unless you changed it"
            PillButton { text: "Shortcuts"; onClicked: SettingsApp.show("keybinds") }
        }
        SettingRow {
            label: "A button in the menu bar"
            hint: "Its place is under Menu Bar"
            Toggle { accessibleName: "Widgets button in the menu bar"; checked: page.barPlace !== ""; onToggled: page.barButton(page.barPlace === "") }
        }
        SettingRow {
            label: "A button in the dock"
            hint: Config.dock.enabled ? "Its place is under Dock" : "The dock is off"
            Toggle { accessibleName: "Widgets button in the dock"; checked: page.inDock; onToggled: Config.set("dock", "widgets", page.inDock ? Config.dock.widgets.filter(x => x !== "widgets") : Array.from(Config.dock.widgets).concat(["widgets"])) }
        }
        SettingRow {
            label: "A corner of the screen"
            hint: "Push the pointer into it"
            PillButton { text: "Hot corners"; onClicked: SettingsApp.show("hotcorners") }
        }
    }

    SettingsPageWidgetsOptions {}

    ResetGroup { sections: ["widgets"] }
}
