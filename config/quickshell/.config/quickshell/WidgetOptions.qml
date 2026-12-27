import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Settings > Widgets, the lower part: what single widgets show. Habits and countdowns are kept with your notes (WidgetData),
// the rest in Config.widgets.
ColumnLayout {
    id: page
    spacing: 20
    Layout.fillWidth: true

    readonly property var clocks: Array.from(Config.widgets.clocks)
    property var zones: []
    property string zoneQuery: ""
    readonly property var zoneMatches: {
        const q = zoneQuery.trim().toLowerCase().replace(/ /g, "_")
        return q && clocks.length < 4 ? zones.filter(z => z.toLowerCase().includes(q) && !clocks.includes(z)).slice(0, 6) : []
    }
    function placeName(zone) { return zone.split("/").pop().replace(/_/g, " ") }
    Process {
        running: true
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: page.zones = text.trim().split("\n") }
    }

    readonly property var apps: Array.from(Config.widgets.apps.length ? Config.widgets.apps : Config.dock.pinned)
    property string appQuery: ""
    readonly property var appMatches: {
        const q = appQuery.trim().toLowerCase()
        return q ? DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(q) && !apps.includes(e.id)).slice(0, 6) : []
    }

    SettingGroup {
        title: "Apps"
        Repeater {
            model: page.apps
            SettingRow {
                id: app
                required property string modelData
                required property int index
                label: DesktopEntries.byId(modelData)?.name ?? modelData
                hint: DesktopEntries.byId(modelData) ? "" : "Not installed"
                PillButton { visible: app.index > 0; text: "Move up"; onClicked: { const l = page.apps.slice(); l.splice(app.index - 1, 0, l.splice(app.index, 1)[0]); Config.set("widgets", "apps", l) } }
                PillButton { visible: page.apps.length > 1; text: "Remove"; onClicked: Config.set("widgets", "apps", page.apps.filter(a => a !== app.modelData)) }
            }
        }
        SettingRow {
            saves: ["widgets.apps"]
            label: "Add an app"
            hint: Config.widgets.apps.length ? "Up to eight show, in this order" : "These are the dock's pinned apps until you change them here"
            TextField { id: appSearch; placeholder: "App name"; onTextChanged: page.appQuery = text }
        }
        Repeater {
            model: page.appMatches
            SettingRow {
                required property var modelData
                label: modelData.name
                hint: modelData.genericName || modelData.comment || ""
                PillButton { text: "Add"; onClicked: { Config.set("widgets", "apps", page.apps.concat([modelData.id])); appSearch.text = "" } }
            }
        }
    }

    SettingGroup {
        title: "Habits"
        Repeater {
            model: WidgetData.habits
            SettingRow {
                required property var modelData
                required property int index
                label: modelData.name
                hint: modelData.days.length === 1 ? "Done on 1 day" : "Done on " + modelData.days.length + " days"
                PillButton { text: "Remove"; onClicked: WidgetData.dropHabit(index) }
            }
        }
        SettingRow {
            label: "Add a habit"
            hint: "Something to do every day, Enter to save"
            TextField { placeholder: "Read 20 pages"; onAccepted: { WidgetData.addHabit(text); text = "" } }
        }
    }

    SettingGroup {
        title: "Countdown"
        Repeater {
            model: WidgetData.countdowns
            SettingRow {
                required property var modelData
                required property int index
                label: modelData.name
                hint: modelData.date
                PillButton { text: "Remove"; onClicked: WidgetData.dropCountdown(index) }
            }
        }
        SettingRow {
            label: "Add a day"
            hint: "Its name and its date, such as 2027-06-30. With none added, it counts to the next day off"
            TextField { id: dayName; width: 150; accessibleName: "Name of the day"; placeholder: "Holiday"; onAccepted: dayDate.forceActiveFocus() }
            TextField { id: dayDate; width: 112; accessibleName: "Date of the day"; placeholder: "2027-06-30"; onTextChanged: invalid = false; onAccepted: addDay.clicked() }
            PillButton {
                id: addDay
                text: "Add"
                enabled: dayName.text.trim() !== "" && dayDate.text !== ""
                onClicked: { if (WidgetData.addCountdown(dayName.text, dayDate.text.trim())) { dayName.text = ""; dayDate.text = "" } else dayDate.invalid = true }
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
            TextField { id: search; placeholder: "City or region"; onTextChanged: page.zoneQuery = text }
        }
        Repeater {
            model: page.zoneMatches
            SettingRow {
                required property string modelData
                label: page.placeName(modelData)
                hint: modelData
                PillButton { text: "Add"; onClicked: { Config.set("widgets", "clocks", page.clocks.concat([modelData])); search.text = "" } }
            }
        }
    }

    SettingGroup {
        title: "Folders"
        SettingRow {
            saves: ["widgets.photos"]
            label: "Photos"
            hint: "Such as ~/Pictures/Family, Enter to save. Empty: Pictures"
            TextField { accessibleName: "Folder for Photos"; placeholder: "Pictures"; text: Config.widgets.photos; onAccepted: Config.set("widgets", "photos", text.trim()) }
        }
        SettingRow {
            saves: ["widgets.folder"]
            label: "Recent files"
            hint: "Such as ~/Documents, Enter to save. Empty: Downloads"
            TextField { accessibleName: "Folder for Recent files"; placeholder: "Downloads"; text: Config.widgets.folder; onAccepted: Config.set("widgets", "folder", text.trim()) }
        }
    }

    SettingGroup {
        title: "Clock and timer"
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
    }

    SettingGroup {
        title: "Weather and calendar"
        SettingRow {
            label: "Places, units and holidays"
            hint: "Shared with the Weather and Calendar panels"
            PillButton { text: "Weather"; onClicked: SettingsApp.show("weather") }
            PillButton { text: "Calendar"; onClicked: SettingsApp.show("calendar") }
        }
    }
}
