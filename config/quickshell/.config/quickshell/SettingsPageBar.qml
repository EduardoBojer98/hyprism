import Quickshell
import QtQuick
import QtQuick.Layouts

// Menu Bar: the items are one layout for every theme; place, size and shape belong to each theme. First its items and the picked item's own settings, then where it
// sits, its size and shape (all saved in Config.bar.layout by the first change; starting points put a ready-made
// one there), and a list of its own or no bar per screen.
ColumnLayout {
    id: page
    spacing: 20

    // ---- items: a copy of the bar to drag them around on ------------------------------------------------
    SettingGroup {
        title: "Items"
        Text {   // the island (Island.qml) owns the middle of the top edge
            visible: Theme.island
            Layout.fillWidth: true
            Layout.margins: 16
            text: "Drag items between the left pill, the island in the middle and the right pill. Changes show on the bar at once."
            color: Theme.subtext
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        BarEditor {
            id: barEditor
            Layout.fillWidth: true
            Layout.margins: 12
            floatOn: page.parent
            onEditRequested: sheet.show()
        }
        Text {
            Layout.fillWidth: true
            Layout.margins: 12
            text: "Click an item to edit it."
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        SettingRow {
            visible: barEditor.onScreen
            label: "Same items as every screen"
            hint: barEditor.screen + " has a list of its own"
            PillButton { text: "Use the shared list"; onClicked: layoutPane.setScreen(barEditor.screen, "Same as every screen") }
        }
    }

    SettingGroup {   // the island's own settings
        visible: Theme.island
        title: "Island"
        SettingRow {   // shared with the lock screen's clock
            label: "24-hour time"
            hint: (Config.bar.clock24 ? "14:40" : "2:40 PM") + ". The lock screen uses it too"
            ConfigToggle { section: "bar"; key: "clock24" }
        }
        SettingRow {
            label: "Pills at the screen edges"
            hint: "The left and right pills sit flush against the screen's sides, like the island hangs from the top"
            ConfigToggle { section: "bar"; key: "pillsAtEdge" }
        }
        SettingRow {
            label: "Spacing"
            hint: "Room above the island's content, and between the side pills and the screen's edges"
            ConfigSlider { section: "bar"; key: "margin"; from: 0; to: 40; step: 1; format: v => v + " px" }
        }
    }

    SettingsSheet {
        id: sheet
        section: "bar"; key: "items"; keys: ["windowTitle", "batteryPercent"]   // SettingsBarItem edits these two as well
        title: BarItems.info(barEditor.current).name
        glyph: BarItems.info(barEditor.current).glyph
        SettingsBarItem { title: ""; editor: barEditor }
    }

    SettingsBarLayout { id: layoutPane; Layout.fillWidth: true; editor: barEditor }

    SettingGroup {   // its readings are the settings of the bar's System info item
        title: "System monitor"
        SettingRow {
            label: "Readings in the bar"
            hint: "Processor, graphics, memory, disk, network and battery figures, in the System info item"
            PillButton { text: "Choose"; onClicked: readings.edit("sysinfo") }
        }
        SettingRow {
            label: "Task manager"
            hint: "Opens with Ctrl+Shift+Esc or a click on the readings in the bar"
            saves: ["system.taskManager"]
            Dropdown {
                width: 240
                readonly property var installed: Sensors.taskManagers.map(id => DesktopEntries.byId(id)).filter(e => e)
                readonly property string saved: Config.system.taskManager
                readonly property string missing: saved !== "auto" && !DesktopEntries.byId(saved) ? saved + " (not installed)" : ""
                options: ["Automatic"].concat(installed.map(e => e.name), missing ? [missing] : [])
                current: saved === "auto" ? "Automatic" : (DesktopEntries.byId(saved)?.name ?? missing)
                onPicked: v => Config.set("system", "taskManager", v === "Automatic" ? "auto" : installed.find(e => e.name === v)?.id ?? saved)
            }
        }
    }
    SettingsSheet {   // one item's settings without picking it in the editor: Readings above, and what Settings' search found
        id: readings
        property string item: "sysinfo"
        function edit(kind) { const l = barEditor.layout; item = [].concat(Array.from(l.start), Array.from(l.center), Array.from(l.end)).find(i => BarItems.base(i) === kind) ?? kind; show() }
        section: "bar"; key: "items"; keys: ["windowTitle", "batteryPercent"]
        title: BarItems.info(item).name
        glyph: BarItems.info(item).glyph
        SettingsBarItem { title: ""; editor: QtObject { readonly property string current: readings.item } }
    }
    Connections { target: SettingsApp; function onEditBarItem(kind) { readings.edit(kind) } }

    // Reset: the clock's and the bar's defaults; the layout goes back to the theme's own
    ResetGroup { sections: ["bar"] }
}
