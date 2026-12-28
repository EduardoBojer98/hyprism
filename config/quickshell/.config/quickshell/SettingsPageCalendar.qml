import QtQuick
import QtQuick.Layouts

// Calendar: what the calendar under the clock marks. Public holidays come from date.nager.at
// (free, no account) for the chosen country; observances and moon phases are computed locally; your own calendars are
// OwnCalendars'.
// Saved in Config.calendar; applied live.
ColumnLayout {
    id: page
    spacing: 20

    Component.onCompleted: Calendar.loadCountries()
    readonly property var countries: Calendar.countries
    function countryName(code) { return countries.find(c => c.countryCode === code)?.name ?? code }

    // what the calendar marks next, with the options below
    SettingGroup {
        title: "Coming up"
        SettingRow { visible: Calendar.soon.length === 0; label: "Nothing in the next two months"; hint: "Turn on holidays, observances or the moon below" }
        Repeater {
            model: Calendar.soon
            SettingRow {
                required property var modelData
                label: (modelData.glyph ? modelData.glyph + "  " : "") + modelData.title
                Text { anchors.verticalCenter: parent.verticalCenter; text: Calendar.locale.toString(modelData.date, "ddd d MMM"); color: Calendar.tone(modelData.kind); font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } } }
            }
        }
    }

    SettingGroup {
        title: "Your calendars"
        Repeater {
            model: OwnCalendars.list
            SettingRow {
                required property var modelData
                label: modelData.name
                hint: OwnCalendars.errors[modelData.id] ?? "From " + modelData.from
                ConfirmButton { enabled: !OwnCalendars.busy; label: "Remove"; ask: "Remove it?"; Accessible.name: text + " " + modelData.name; onConfirmed: OwnCalendars.remove(modelData.id) }
            }
        }
        SettingRow {
            label: "Add a calendar"
            hint: OwnCalendars.note !== "" ? "That didn't work: " + OwnCalendars.note
                : "Its iCal address, or an .ics file. Google: the calendar's settings, \"Secret address in iCal format\". Nextcloud: the calendar's share menu, \"Copy subscription link\". Read only"
            TextField { id: calName; width: 110; placeholder: "Name"; accessibleName: "Name of the calendar" }
            TextField { id: calAddress; width: 210; placeholder: "https://…"; accessibleName: "iCal address or file"; invalid: OwnCalendars.note !== ""; onAccepted: page.addCalendar() }
            PillButton { enabled: !OwnCalendars.busy && calAddress.text.trim() !== ""; text: OwnCalendars.busy ? "Checking…" : "Add"; onClicked: page.addCalendar() }
        }
        SettingRow {
            visible: OwnCalendars.list.length > 0
            label: "Fetch now"
            hint: "Happens by itself every half hour. The addresses are kept on this computer in a private file, not in an export of your settings"
            PillButton { text: "Fetch"; onClicked: OwnCalendars.refresh() }
        }
    }
    function addCalendar() { if (calAddress.text.trim() !== "" && !OwnCalendars.busy) OwnCalendars.add(calName.text.trim(), calAddress.text.trim()) }
    Connections { target: OwnCalendars; function onAdded() { calName.text = ""; calAddress.text = "" } }

    SettingGroup {
        title: "Events"
        SettingRow {
            label: "Public holidays"
            hint: "Days off in your country, shown in your accent colour"
            ConfigToggle { section: "calendar"; key: "holidays" }
        }
        SettingRow {
            saves: ["calendar.country"]
            visible: Config.calendar.holidays
            label: "Country"
            hint: page.countries.length ? "" : "Holiday list unavailable offline (it loads once with internet)"
            Dropdown {
                width: 220
                options: page.countries.length ? page.countries.map(c => c.name) : [Config.calendar.country]
                current: page.countryName(Config.calendar.country)
                onPicked: v => Config.set("calendar", "country", page.countries.find(c => c.name === v)?.countryCode ?? Config.calendar.country)
            }
        }
        SettingRow {
            visible: Config.calendar.holidays
            label: "Names in the local language"
            hint: "e.g. Божић instead of Christmas Day"
            ConfigToggle { section: "calendar"; key: "localNames" }
        }
        SettingRow {
            label: "Global observances"
            hint: "Valentine's Day, Earth Day, Halloween, New Year's Eve and other worldwide days"
            ConfigToggle { section: "calendar"; key: "observances" }
        }
        SettingRow {
            label: "Moon phases"
            hint: "New moon, quarters and full moon"
            ConfigToggle { section: "calendar"; key: "moon" }
        }
    }

    SettingGroup {
        title: "Layout"
        SettingRow {
            label: "Week starts on"
            ConfigChoice { section: "calendar"; key: "firstDay"; values: ["monday", "sunday"]; labels: ["Monday", "Sunday"] }
        }
        SettingRow {
            label: "Week numbers"
            hint: "ISO week number beside each row"
            ConfigToggle { section: "calendar"; key: "weekNumbers" }
        }
    }

    ResetGroup { sections: ["calendar"] }
}
