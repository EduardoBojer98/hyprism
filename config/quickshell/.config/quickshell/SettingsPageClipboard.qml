import Quickshell
import QtQuick
import QtQuick.Layouts
import "ClipKind.js" as ClipKind

// Clipboard: what the history (Super+V, kept by ~/.local/bin/clipstore) holds now, how long it stays, what is saved, pasting.
// Limits apply on the next copy.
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

    // ---- what is kept now: how much, since when, and of what kind ----
    readonly property var kinds: Clipboard.types.map(t => ({ name: Clipboard.typeNames[t], n: Clipboard.entries.filter(e => e.type === t).length }))
        .sort((a, b) => b.n - a.n)
    readonly property int pins: Clipboard.entries.filter(e => e.pinned).length
    readonly property int total: Clipboard.entries.length
    function tone(i) { return Qt.alpha(Theme.accent, [1, 0.65, 0.42, 0.27, 0.16][i]) }
    Component.onCompleted: { Clipboard.now = new Date(); Clipboard.reload() }
    Connections { target: SettingsApp; function onOpenChanged() { if (SettingsApp.open) { Clipboard.now = new Date(); Clipboard.reload() } } }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: summary.implicitHeight + Theme.spaceL * 2
        radius: Theme.radius
        color: Theme.fill
        border { color: Theme.stroke; width: 1 }
        ColumnLayout {
            id: summary
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spaceL }
            spacing: Theme.spaceM
            PanelHead {
                big: page.total
                title: page.total === 1 ? "copy kept" : "copies kept"
                sub: page.total === 0 ? (Config.clipboard.paused ? "Nothing is saved while paused" : "Copy something and it shows up here")
                    : [(ClipKind.daysAgo(Clipboard.since, Clipboard.now.getTime()) > 0 ? "Since " + Qt.formatDate(new Date(Clipboard.since), "d MMMM") : "Since today"),
                       Clipboard.sizeText(Clipboard.entries.reduce((n, e) => n + e.size, 0)), page.pins ? page.pins + " pinned" : ""].filter(s => s).join(" · ")
                PillButton { text: "Open history"; onClicked: { SettingsApp.open = false; Clipboard.toggle() } }
            }
            Row {   // how the kinds share it
                id: bar
                visible: page.total > 0
                Layout.fillWidth: true
                spacing: 2
                Repeater {
                    model: page.kinds
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: Math.max(4, (bar.width - (page.kinds.length - 1) * bar.spacing - 4 * page.kinds.length) * modelData.n / page.total + 4)
                        height: 8
                        radius: Theme.radius === 0 ? 0 : 4
                        color: page.tone(index)
                    }
                }
            }
            Flow {
                visible: page.total > 0
                Layout.fillWidth: true
                spacing: Theme.spaceL
                Repeater {
                    model: page.kinds
                    Row {
                        required property var modelData
                        required property int index
                        spacing: Theme.spaceXs + 2
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: Theme.radius === 0 ? 0 : 4; color: page.tone(parent.index) }
                        Text { text: parent.modelData.name + "  " + parent.modelData.n; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption; features: { "tnum": 1 } } }
                    }
                }
            }
        }
    }

    SettingGroup {
        title: "How long"
        SettingRow {
            label: "Keep up to"
            hint: "The oldest go first, and so do they past 256 MB. Pinned ones are always kept"
            ConfigChoice { section: "clipboard"; key: "maxItems"; values: [100, 300, 1000, 2000]; labels: ["100", "300", "1000", "2000"] }
        }
        SettingRow {
            label: "Forget after"
            hint: "Saved on this computer: a restart doesn't clear it"
            ConfigChoice { section: "clipboard"; key: "maxAgeDays"; values: [1, 7, 30, 90, 0]; labels: ["1 day", "1 week", "1 month", "3 months", "Never"] }
        }
        SettingRow {
            label: "Ready to paste after a restart"
            hint: "The last thing you copied is on the clipboard again when you log in"
            ConfigToggle { section: "clipboard"; key: "restore" }
        }
        SettingRow {
            label: "Clear history"
            hint: "Removes everything except pinned entries"
            ConfirmButton { enabled: page.total > page.pins; onConfirmed: Clipboard.run(["clear"]) }
        }
    }

    SettingGroup {
        title: "What is saved"
        SettingRow {
            label: "Pause history"
            hint: "Nothing new is saved while paused"
            ConfigToggle { section: "clipboard"; key: "paused" }
        }
        SettingRow {
            label: "Save images"
            hint: "Copied pictures and screenshots, up to 20 MB each"
            ConfigToggle { section: "clipboard"; key: "images" }
        }
        SettingRow {
            label: "Skip passwords"
            hint: Config.clipboard.skipSensitive ? "Copies that password managers mark as secret are never saved"
                                                 : "Off: passwords you copy are saved on this computer as readable text"
            ConfigToggle { section: "clipboard"; key: "skipSensitive" }
        }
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
    }

    ResetGroup { sections: ["clipboard"] }
}
