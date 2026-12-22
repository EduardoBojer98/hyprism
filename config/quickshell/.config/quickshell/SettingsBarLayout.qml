import Quickshell
import QtQuick
import QtQuick.Layouts

// Menu Bar > Layout and Screens: the bar is one layout (Config.bar.layout: items, place, size, shape, dock) shared
// by every screen and theme once you change it. "Start from" copies a set of items into it, and a
// screen can have a list of its own or no bar.
ColumnLayout {
    id: lay
    spacing: 20

    required property var editor                       // the BarEditor "Start from" fills
    readonly property var b: Config.bar
    readonly property var names: Object.keys(b.presets ?? {})
    readonly property var shipped: Object.keys(fresh.bar.presets)   // the built-in ones, as they ship
    readonly property var screens: Quickshell.screens.filter(s => Machine.realScreen(s.name))
    readonly property var ownScreens: Object.keys(b.monitors ?? {}).filter(n => typeof b.monitors[n] === "object")

    ConfigData { id: fresh }

    function clone(o) { return JSON.parse(JSON.stringify(o ?? {})) }
    function lists(p) { return { start: Array.from(p.start ?? []), center: Array.from(p.center ?? []), end: Array.from(p.end ?? []) } }
    function startFrom(name) { editor.save(lists(b.presets[name])) }
    // what each ready-made layout is for (Config.bar.presets as they ship)
    readonly property var about: ({
        minimal: "The fewest items, for a small screen or a quiet desktop",
        full: "Everything at a glance, for a big screen",
        laptop: "Battery, brightness and power mode up front",
        external: "For a desk monitor: weather, music and the tray"
    })
    function same(p) { return JSON.stringify(lists(p)) === JSON.stringify(lists(editor.lists())) }
    function setScreen(name, pick) {
        const key = Displays.keyForName(name)   // hiddenOn keeps the screen's description; the per-screen items stay by connector
        const hidden = Array.from(b.hiddenOn).filter(n => n !== name && n !== key), map = clone(b.monitors)
        if (pick === "No bar") { hidden.push(key); delete map[name] }
        else if (pick === "Its own items") map[name] = typeof map[name] === "object" ? map[name] : lists(Theme.barLayout)
        else delete map[name]
        Config.set("bar", "hiddenOn", hidden)
        Config.set("bar", "monitors", map)
        editor.screen = pick === "Its own items" ? name : editor.screen === name ? "" : editor.screen
    }

    SettingGroup {
        title: "Ready-made layouts"
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: Theme.spaceL
            spacing: Theme.spaceM
            Repeater {
                model: lay.shipped.filter(n => lay.names.includes(n))
                LayoutStrip {
                    required property string modelData
                    name: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                    about: lay.about[modelData] ?? ""
                    sides: lay.b.presets[modelData]
                    chosen: lay.same(sides)
                    onPicked: lay.startFrom(modelData)
                }
            }
        }
        SettingRow {
            label: "Standard"
            hint: "The bar as it came: its items, place, size and shape"
            PillButton { text: "Use"; Accessible.name: "Start from Standard"; onClicked: Theme.useThemeLayout() }
        }
    }

    SettingGroup {
        visible: lay.screens.length > 1
        title: "Screens"
        SettingRow {
            label: "Editing"
            hint: "Which bar the editor below changes"
            Dropdown {
                Accessible.name: "Bar to edit"
                options: ["Every screen"].concat(lay.ownScreens)
                current: lay.editor.onScreen ? lay.editor.screen : "Every screen"
                onPicked: v => lay.editor.screen = v === "Every screen" ? "" : v
            }
        }
        Repeater {
            model: lay.screens
            SettingRow {
                required property var modelData
                label: modelData.name
                hint: modelData.width + " × " + modelData.height + (modelData.model ? " · " + modelData.model : "")
                Dropdown {
                    Accessible.name: "Bar on " + modelData.name
                    options: ["Same as every screen", "Its own items", "No bar"]
                    current: lay.b.hiddenOn.some(k => Displays.matches(k, modelData)) ? "No bar" : typeof lay.b.monitors?.[modelData.name] === "object" ? "Its own items" : "Same as every screen"
                    onPicked: v => lay.setScreen(modelData.name, v)
                }
            }
        }
    }
}
