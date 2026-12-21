import Quickshell
import QtQuick
import QtQuick.Layouts

// System monitor: the readings the bar's System info item shows (its own settings, the same ones as Menu Bar >
// System info) and the app that opens from a click on them or Ctrl+Shift+Esc. Saved in bar.items.sysinfo
// and Config.system.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    SettingsBarItem { title: "Readings in the bar"; editor: QtObject { readonly property string current: "sysinfo" } }

    SettingGroup {
        title: "Task manager"
        SettingRow {
            label: "Task manager"
            hint: "Opens with Ctrl+Shift+Esc or a click on the temperatures in the bar"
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
}
