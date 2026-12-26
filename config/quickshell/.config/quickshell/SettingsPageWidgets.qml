import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Widgets: the panel at the side of the screen (Super+D): which widgets are on it, the side it comes from, and the
// World clock's places. Their order is easier to change on the panel itself (Edit the panel).
ColumnLayout {
    id: page
    spacing: 20

    readonly property var clocks: Array.from(Config.widgets.clocks)
    readonly property var screens: Quickshell.screens.filter(s => Machine.realScreen(s.name))
    property var zones: []
    property string query: ""
    readonly property var matches: {
        const q = query.trim().toLowerCase().replace(/ /g, "_")
        return q ? zones.filter(z => z.toLowerCase().includes(q) && !clocks.includes(z)).slice(0, 6) : []
    }
    // the panel's button on the bar (the shared layout) and on the dock
    readonly property string barPlace: ["start", "center", "end"].find(k => Array.from(Theme.barLayout[k]).some(id => BarItems.base(id) === "widgets")) ?? ""
    readonly property bool inDock: Config.dock.widgets.includes("widgets")
    function barButton(on) {
        if (on) { Theme.setLayout({ start: Array.from(Theme.barLayout.start).concat(["widgets"]) }); return }
        const l = {}
        l[barPlace] = Array.from(Theme.barLayout[barPlace]).filter(id => BarItems.base(id) !== "widgets")
        Theme.setLayout(l)
    }
    function placeName(zone) { return zone.split("/").pop().replace(/_/g, " ") }
    Process {
        running: true
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: page.zones = text.trim().split("\n") }
    }

    SettingGroup {
        title: "Panel"
        DesktopPreview { show: "widgets"; Layout.fillWidth: true; Layout.topMargin: 4 }
        SettingRow {
            saves: ["widgets.items"]
            label: "Arrange it"
            hint: "On the panel itself: drag to move a widget, change its size, or remove it"
            PillButton { text: "Edit the panel"; primary: true; onClicked: Widgets.show("", true) }
        }
        SettingRow {
            label: "Place"
            hint: Widgets.pinned ? "Always there, behind your windows. The bar, the dock or the key bring it over them" : "Slides in over your windows when you open it"
            ConfigChoice { section: "widgets"; key: "place"; values: ["panel", "desktop"]; labels: ["Side panel", "On the desktop"] }
        }
        SettingRow {
            saves: ["widgets.screen"]
            visible: Widgets.pinned && page.screens.length > 1
            label: "Screen"
            hint: "Opened on another one, it slides in there as a side panel"
            Dropdown {
                width: 220
                accessibleName: "Screen with the widgets"
                options: page.screens.map(s => s.name)
                current: Widgets.home?.name ?? ""
                onPicked: v => Config.set("widgets", "screen", Displays.keyForName(v))
            }
        }
        SettingRow {
            label: "Side of the screen"
            ConfigChoice { section: "widgets"; key: "side"; values: ["left", "right"]; labels: ["Left", "Right"] }
        }
        SettingRow {
            saves: ["widgets.cell"]
            label: "Size"
            hint: "A small widget is " + Config.widgets.cell + " px wide"
            PresetSlider {
                values: [146, 158, 182]
                options: ["Small", "Medium", "Large"]
                from: 146; to: 200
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

    SettingGroup {
        title: "Widgets"
        Repeater {
            model: Object.keys(Widgets.all)
            SettingRow {
                id: row
                required property string modelData
                readonly property var info: Widgets.all[modelData]
                readonly property bool on: !Widgets.unused.includes(modelData)
                label: info.name
                hint: info.about
                Row {
                    spacing: Theme.spaceM
                    Choice {
                        visible: row.on && row.info.sizes.length > 1
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property var sizes: ["s", "m", "l"].filter(s => row.info.sizes.includes(s))
                        accessibleName: row.info.name + ", size"
                        options: sizes.map(s => Widgets.sizeNames[s])
                        index: sizes.indexOf(Widgets.sizeOf(row.modelData))
                        onPicked: i => Widgets.resize(row.modelData, sizes[i])
                    }
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        accessibleName: row.info.name
                        checked: row.on
                        onToggled: if (row.on) Widgets.remove(row.modelData); else Widgets.add(row.modelData)
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "What they show"
        SettingRow {
            label: "Clock: seconds hand"
            ConfigToggle { section: "widgets"; key: "seconds" }
        }
        SettingRow {
            label: "Timer: ring"
            hint: "A sound with the notification when the time is up"
            ConfigToggle { section: "widgets"; key: "ring" }
        }
        SettingRow {
            label: "Timer: minutes"
            hint: "1 to 600, Enter to save. Quick lengths are on the widget itself"
            TextField { width: 96; accessibleName: "Timer length in minutes"; text: WidgetData.length; onAccepted: { const m = Math.round(Number(text)); if (m > 0) WidgetData.setLength(m); text = Qt.binding(() => WidgetData.length) } }
        }
        SettingRow {
            saves: ["widgets.folder"]
            label: "Recent files: folder"
            hint: "Such as ~/Documents, Enter to save. Empty: Downloads"
            TextField { accessibleName: "Folder for Recent files"; placeholder: "Downloads"; text: Config.widgets.folder; onAccepted: Config.set("widgets", "folder", text.trim()) }
        }
        SettingRow {
            label: "Weather and calendar"
            hint: "They use your places, units, holidays and first day of the week"
            Row {
                spacing: Theme.spaceS
                PillButton { text: "Weather"; onClicked: SettingsApp.show("weather") }
                PillButton { text: "Calendar"; onClicked: SettingsApp.show("calendar") }
            }
        }
    }

    SettingGroup {
        title: "World clock"
        Repeater {
            model: page.clocks
            SettingRow {
                required property string modelData
                label: page.placeName(modelData)
                hint: modelData
                PillButton { text: "Remove"; onClicked: Config.set("widgets", "clocks", page.clocks.filter(z => z !== modelData)) }
            }
        }
        SettingRow {
            saves: ["widgets.clocks"]
            visible: page.clocks.length < 4
            label: "Add a place"
            hint: "Up to four. Search by continent or a large city"
            TextField { id: search; placeholder: "City or region"; onTextChanged: page.query = text }
        }
        Repeater {
            model: page.clocks.length < 4 ? page.matches : []
            SettingRow {
                required property string modelData
                label: page.placeName(modelData)
                hint: modelData
                PillButton { text: "Add"; onClicked: { Config.set("widgets", "clocks", page.clocks.concat([modelData])); search.text = "" } }
            }
        }
    }

    ResetGroup { sections: ["widgets"] }
}
