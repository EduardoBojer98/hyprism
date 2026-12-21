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
            text: "The island in the middle shows the time, what's playing and your notifications. Below are the two pills at each end of the top edge: what you add, remove or move here changes them at once. Clock, date, media and notifications (and the weather, when it is in the island) live there, so they aren't listed."
            color: Theme.subtext
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.fontLabel }
        }
        BarEditor {
            id: barEditor
            Layout.fillWidth: true
            Layout.margins: 12
            floatOn: page.parent
        }
        SettingRow {
            visible: barEditor.onScreen
            label: "Same items as every screen"
            hint: barEditor.screen + " has a list of its own"
            PillButton { text: "Use the shared list"; onClicked: layoutPane.setScreen(barEditor.screen, "Same as every screen") }
        }
    }

    SettingGroup {   // what the island shows besides the time and the bell
        visible: Theme.island
        title: "Island"
        SettingRow {   // shared with the lock screen's clock
            label: "24-hour time"
            hint: (Config.bar.clock24 ? "14:40" : "2:40 PM") + ". The lock screen uses it too"
            ConfigToggle { section: "bar"; key: "clock24" }
        }
        SettingRow {
            label: "Date beside the time"
            hint: Qt.formatDateTime(Sys.now, Sys.h24 ? "HH:mm" : "h:mm AP") + "  " + Qt.formatDate(Sys.now, "ddd d MMM")
            ConfigToggle { section: "bar"; key: "islandDate" }
        }
        SettingRow {
            label: "Weather in the island"
            hint: "Beside the bell instead of in the right pill; a click opens the forecast"
            ConfigToggle { section: "bar"; key: "islandWeather" }
        }
        SettingRow {
            label: "Spacing"
            hint: "Room above the island's content, and between the side pills and the screen's edges"
            ConfigSlider { section: "bar"; key: "margin"; from: 0; to: 40; step: 1; format: v => v + " px" }
        }
    }

    SettingsBarItem { editor: barEditor }

    SettingsBarLayout { id: layoutPane; Layout.fillWidth: true; editor: barEditor }

    // Reset: the clock's and the bar's defaults; the layout goes back to the theme's own
    ResetGroup { sections: ["bar"] }
}
