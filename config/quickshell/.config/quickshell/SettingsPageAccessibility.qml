import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Accessibility: larger text and pointer, stronger contrast, a colour filter, zoom, less motion, and the on-screen
// keyboard. Config.access holds what is new here; the rest is the same option as on its own page.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    readonly property var filters: [["none", "None"], ["grey", "Greyscale"], ["invert", "Dark and light swapped"], ["protan", "Red-blind (protanopia)"], ["deutan", "Green-blind (deuteranopia)"], ["tritan", "Blue-blind (tritanopia)"]]

    SettingGroup {
        title: "Seeing"
        SettingRow {
            label: "Text in the desktop"
            hint: "Menu bar, panels and Settings"
            ConfigSlider { section: "appearance"; key: "fontScale"; from: 0.85; to: 1.25; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
        SettingRow {
            label: "Text in apps"
            hint: "Apps that follow the system's text size; some need a restart"
            ConfigSlider { section: "access"; key: "appText"; from: 1; to: 2; step: 0.05; format: v => Math.round(v * 100) + "%" }
        }
        SettingRow {
            label: "Higher contrast"
            hint: "Stronger text and lines, and nothing see-through"
            ConfigToggle { section: "access"; key: "contrast" }
        }
        SettingRow {
            label: "Pointer size"
            ConfigSlider { section: "appearance"; key: "cursorSize"; from: 16; to: 64; step: 8; format: v => v + " px" }
        }
    }

    // ---- zoom isn't saved (hypr/modules/access.lua): asked from Hyprland when the page opens and after a change
    property real zoom: 1
    Process { id: zoomRead; running: true; command: ["hyprctl", "getoption", "cursor:zoom_factor", "-j"]; stdout: StdioCollector { onStreamFinished: { try { page.zoom = JSON.parse(text).float ?? 1 } catch (e) {} } } }
    Process { id: zoomSet; onExited: zoomRead.running = true }
    Timer { interval: 2000; repeat: true; running: SettingsApp.open; onTriggered: zoomRead.running = true }
    readonly property var steps: [1, 1.5, 2, 3]

    SettingGroup {
        title: "Zoom and colours"
        SettingRow {
            label: "Zoom in at the pointer"
            hint: "Super and = to zoom in, Super and - to zoom out, any time"
            Choice {
                options: ["Off", "1.5×", "2×", "3×"]
                index: page.steps.findIndex(s => Math.abs(s - page.zoom) < 0.05)
                onPicked: i => { zoomSet.command = ["hyprctl", "eval", "zoom_to(" + page.steps[i] + ")"]; zoomSet.running = true }
            }
        }
        SettingRow {
            label: "Colour filter"
            saves: ["access.filter"]
            hint: "Over every screen. The blindness filters move colours you can't tell apart to ones you can"
            Dropdown {
                width: 260
                accessibleName: "Colour filter"
                options: page.filters.map(f => f[1])
                current: page.filters.find(f => f[0] === Config.access.filter)?.[1] ?? "None"
                onPicked: v => Config.set("access", "filter", page.filters.find(f => f[1] === v)[0])
            }
        }
        Row {   // to judge a filter: colours people mix up
            Layout.margins: Theme.spaceL
            Layout.topMargin: 0
            spacing: 6
            Repeater {
                model: ["#d64545", "#d98c30", "#c9b63a", "#5a9e4b", "#3a9d9d", "#4a78d0", "#8a5bc7", "#c75b9b"]   // palette: a colour chart
                Rectangle { required property string modelData; width: 34; height: 22; radius: Theme.radiusSmall / 2; color: modelData }
            }
        }
    }

    SettingGroup {
        title: "Moving"
        SettingRow {
            label: "Animations"
            hint: "Reduced: short fades only, nothing slides, scales or bounces"
            ConfigChoice { section: "appearance"; key: "motion"; values: ["full", "reduced", "off"]; labels: ["Full", "Reduced", "Off"] }
        }
        SettingRow {
            label: "Time to read a notification"
            hint: "How long one stays on screen"
            ConfigSlider { section: "notifications"; key: "timeoutSec"; from: 2; to: 30; step: 1; format: v => v + " s" }
        }
    }

    SettingGroup {
        title: "Typing and pointing"
        SettingRow { label: "On-screen keyboard"; hint: "And what the touchscreen does"; PillButton { text: "Touch & Tablet"; onClicked: SettingsApp.show("touch") } }
        SettingRow { label: "Key repeat"; hint: "A longer delay stops double letters"; PillButton { text: "Keyboard"; onClicked: SettingsApp.show("input") } }
        SettingRow { label: "Pointer speed, left-handed mouse, drag lock"; PillButton { text: "Mouse & Touchpad"; onClicked: SettingsApp.show("mouse") } }
    }

    ResetGroup { sections: ["access"] }
}
