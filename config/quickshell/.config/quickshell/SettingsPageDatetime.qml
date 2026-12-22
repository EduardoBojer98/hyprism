import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Date & Time: the time zone and the clock, through timedatectl (the system asks for your password itself).
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    property var state: ({})        // timedatectl show: Timezone, NTP, NTPSynchronized
    property var zones: []
    property string query: ""
    property string error: ""
    readonly property bool auto: state.NTP === "yes"
    function place(z) { return String(z ?? "").split("/").pop().replace(/_/g, " ") }
    readonly property var matches: {
        const q = query.trim().toLowerCase().replace(/ /g, "_")
        return q ? zones.filter(z => z.toLowerCase().includes(q) && z !== state.Timezone).slice(0, 8) : []
    }

    Process {
        id: read
        running: true
        command: ["timedatectl", "show"]
        stdout: StdioCollector { onStreamFinished: { const o = {}; for (const l of text.trim().split("\n")) { const i = l.indexOf("="); o[l.slice(0, i)] = l.slice(i + 1) } page.state = o } }
    }
    Process { running: true; command: ["timedatectl", "list-timezones"]; stdout: StdioCollector { onStreamFinished: page.zones = text.trim().split("\n") } }
    Process {
        id: change
        stderr: StdioCollector { id: changeErr }
        onExited: code => { page.error = code === 0 ? "" : changeErr.text.trim().split("\n").pop() || "Not changed"; read.running = true }
    }
    function set(args) { if (change.running) return; change.command = ["timedatectl"].concat(args); change.running = true }
    SystemClock { id: clock; precision: SystemClock.Seconds }

    SettingGroup {
        SettingRow {
            label: Qt.formatDateTime(clock.date, Sys.h24 ? "HH:mm:ss" : "h:mm:ss ap")
            hint: Qt.locale("en_GB").toString(clock.date, "dddd d MMMM yyyy") + " · " + page.place(page.state.Timezone)
        }
    }

    SettingGroup {
        title: "Clock"
        SettingRow {
            label: "Set the time from the internet"
            hint: page.error !== "" ? page.error : !page.auto ? "Off: the clock can drift" : page.state.NTPSynchronized === "yes" ? "On, and in step" : "On, waiting for an answer"
            Toggle { anchors.verticalCenter: parent.verticalCenter; checked: page.auto; accessibleName: "Set the time from the internet"; onToggled: on => page.set(["set-ntp", on ? "true" : "false"]) }
        }
        SettingRow {
            visible: page.state.NTP === "no"
            label: "Set it yourself"
            hint: "Year-month-day hour:minute"
            TextField { id: own; width: 170; accessibleName: "Date and time"; placeholder: "2026-12-31 18:30"; invalid: text !== "" && !/^\d{4}-\d\d-\d\d ([01]\d|2[0-3]):[0-5]\d$/.test(text) }
            PillButton { text: "Set"; enabled: own.text !== "" && !own.invalid; onClicked: page.set(["set-time", own.text + ":00"]) }
        }
        SettingRow {
            label: "24-hour time"
            hint: "Bar and lock screen; a clock in the bar can have its own"
            ConfigToggle { section: "bar"; key: "clock24" }
        }
        SettingRow {
            label: "Week starts on"
            ConfigChoice { section: "calendar"; key: "firstDay"; values: ["monday", "sunday"]; labels: ["Monday", "Sunday"] }
        }
    }

    SettingGroup {
        title: "Time zone"
        SettingRow {
            label: page.place(page.state.Timezone)
            hint: String(page.state.Timezone ?? "") + " · search for a big city near you to change it"
            TextField { id: search; width: 200; placeholder: "City"; accessibleName: "Search a time zone"; onTextChanged: page.query = text }
        }
        Repeater {
            model: page.matches
            SettingRow {
                id: zone
                required property string modelData
                label: page.place(modelData)
                hint: modelData
                PillButton { text: "Use"; Accessible.name: "Use " + zone.label; onClicked: { page.set(["set-timezone", zone.modelData]); search.text = "" } }
            }
        }
    }
}
