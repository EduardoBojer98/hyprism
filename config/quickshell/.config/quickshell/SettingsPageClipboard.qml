import Quickshell
import QtQuick
import QtQuick.Layouts

// Clipboard: history kept by ~/.local/bin/clipstore (Super+V). Limits apply on the next copy.
ColumnLayout {
    id: page
    spacing: 20
    property string query: ""
    readonly property var matches: {
        const q = query.trim().toLowerCase()
        if (!q) return []
        return DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(q) && !Config.clipboard.ignore.includes(page.classOf(e)))
            .sort((a, b) => a.name.localeCompare(b.name)).slice(0, 5)
    }
    function classOf(e) { return e.startupClass || e.id }   // what its windows call themselves
    function nameOf(c) { return DesktopEntries.heuristicLookup(c)?.name ?? c }

    SettingGroup {
        title: "History"
        SettingRow {
            label: "Pause history"
            hint: "Nothing new is saved while paused"
            ConfigToggle { section: "clipboard"; key: "paused" }
        }
        SettingRow {
            label: "Keep up to"
            ConfigChoice { section: "clipboard"; key: "maxItems"; values: [50, 300, 1000]; labels: ["50", "300", "1000"] }
        }
        SettingRow {
            label: "Forget entries after"
            hint: "Pinned entries are always kept"
            ConfigChoice { section: "clipboard"; key: "maxAgeDays"; values: [1, 7, 30, 90, 0]; labels: ["1 day", "1 week", "1 month", "3 months", "Never"] }
        }
        SettingRow {
            label: "Save images"
            ConfigToggle { section: "clipboard"; key: "images" }
        }
        SettingRow {
            label: "Skip passwords"
            hint: "Copies that password managers mark as secret are never saved"
            ConfigToggle { section: "clipboard"; key: "skipSensitive" }
        }
    }

    SettingGroup {
        title: "Private"
        SettingRow {
            label: "Clear when the screen locks"
            hint: "Pinned entries stay"
            ConfigToggle { section: "clipboard"; key: "clearOnLock" }
        }
        SettingRow {
            saves: ["clipboard.ignore"]
            label: "Never keep copies from"
            hint: Config.clipboard.ignore.length ? "Click one to remove it" : "A password manager or a banking app, for example"
            Flow {
                width: Math.min(300, implicitWidth)
                spacing: 4
                Repeater {
                    model: Config.clipboard.ignore
                    Chip {
                        required property string modelData
                        icon: "\u{F0156}"; label: page.nameOf(modelData); accessibleName: "Remove " + label; active: true
                        onClicked: Config.set("clipboard", "ignore", Array.from(Config.clipboard.ignore).filter(a => a !== modelData))
                    }
                }
            }
            TextField { id: find; width: 160; placeholder: "Search apps"; onTextChanged: page.query = text }
        }
        Repeater {
            model: page.matches
            AppRow {
                required property var modelData
                entry: modelData
                action: "Add"
                onTriggered: { Config.set("clipboard", "ignore", Array.from(Config.clipboard.ignore).concat([page.classOf(modelData)])); find.text = "" }
            }
        }
    }

    SettingGroup {
        title: "Pasting"
        SettingRow {
            label: "Paste automatically"
            hint: "Choosing an entry pastes it into the app you were in. Off: it's copied, press Ctrl+V yourself"
            ConfigToggle { section: "clipboard"; key: "autoPaste" }
        }
        SettingRow {
            label: "Clear history"
            hint: "Removes everything except pinned entries"
            PillButton { text: "Clear"; onClicked: Clipboard.run(["clear"]) }
        }
    }

    ResetGroup { sections: ["clipboard"] }
}
