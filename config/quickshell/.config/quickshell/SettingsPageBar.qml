import Quickshell
import QtQuick
import QtQuick.Layouts

// Menu Bar: the items are one layout for every theme; place, size and shape belong to each theme. First its items and the picked item's own settings, then where it
// sits, its size and shape (all saved in Config.bar.layout by the first change; "Use the theme's" puts the theme's
// own back), starting points, and a list of its own or no bar per screen.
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
            text: "The island in the middle shows the middle list, in that order, just like the two pills at each end of the top edge. Drag items into it, out of it or around in it: the clock opens the calendar, media and notifications open their views, and any other item sits there as it does in a pill. What you change here shows at once."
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

    // Reset: the clock's and the bar's defaults; the layout goes back to the theme's own
    ResetGroup { sections: ["bar"] }
}
