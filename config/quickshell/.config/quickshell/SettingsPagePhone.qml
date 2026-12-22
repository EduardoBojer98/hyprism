import Quickshell
import QtQuick
import QtQuick.Layouts

// Phone: KDE Connect on/off, your phones, things to do with the one in use, pairing, and what it shares (Phone.qml).
ColumnLayout {
    id: page
    spacing: 20

    // fresh reads only while Settings is on screen (it keeps its page when it closes)
    readonly property bool live: SettingsApp.open
    onLiveChanged: Phone.watch(live)
    Component.onCompleted: if (live) Phone.watch(true)
    Component.onDestruction: if (live) Phone.watch(false)
    readonly property var d: Phone.phone
    property string expanded   // the open row: a device's id
    function glyphFor(type) { return ({ tablet: "\u{F04F6}", laptop: "\u{F0322}", desktop: "\u{F0379}", tv: "\u{F0502}" })[type] ?? Phone.glyph }

    SettingGroup {
        SettingRow {
            label: "Phone link"
            hint: ({ off: "Off: KDE Connect is stopped",
                     missing: "Needs KDE Connect on this computer and the KDE Connect app on your phone (Android, or iPhone from the App Store)",
                     starting: "Starting KDE Connect…",
                     none: "Looking for your phone…",
                     unpaired: "Pair your phone below",
                     away: (page.d?.name ?? "") + " isn't nearby",
                     ready: "Connected to " + (page.d?.name ?? "") })[Phone.state]
            Toggle { checked: Phone.enabled; onToggled: on => Phone.setEnabled(on) }
        }
        SettingRow {
            visible: Phone.state === "missing"
            label: "Install KDE Connect"
            hint: "Opens a terminal that installs the missing packages (asks for your password)"
            PillButton { text: "Install"; primary: true; onClicked: Phone.install() }
        }
        SettingRow {
            visible: Phone.state === "starting" && Phone.read
            label: "KDE Connect isn't answering"
            hint: "Start it by hand; it starts by itself at the next login"
            PillButton { text: "Start"; primary: true; onClicked: Phone.start() }
        }
    }

    SettingGroup {
        title: "Do now"
        visible: Phone.enabled && page.d !== null
        SettingRow {
            label: "Find my phone"
            hint: Phone.ready ? "Rings it, even on silent" : "When the phone is nearby"
            PillButton { text: "Ring"; enabled: Phone.ready; onClicked: Phone.ring() }
        }
        SettingRow {
            label: "Send files"
            hint: "Also from the Control Center and the launcher (Send files to my phone)"
            PillButton { text: "Choose…"; enabled: Phone.ready; onClicked: Phone.pick() }
        }
        SettingRow {
            label: "Send the clipboard"
            hint: "What you copied last, ready to paste on the phone"
            PillButton { text: "Send"; enabled: Phone.ready; onClicked: Phone.sendClipboard() }
        }
    }

    SettingGroup {
        title: Phone.paired.length > 1 ? "My phones" : "My phone"
        visible: Phone.enabled && Phone.paired.length > 0
        Repeater {
            model: ScriptModel { values: Phone.paired; objectProp: "id" }
            SettingsDeviceRow {
                id: prow
                required property var modelData
                readonly property bool chosen: modelData.id === page.d?.id
                glyph: page.glyphFor(modelData.type)
                title: modelData.name
                selected: chosen && modelData.reachable
                tail: Phone.battGlyph(modelData)
                warn: modelData.reachable && modelData.charge >= 0 && modelData.charge <= 15 && !modelData.charging
                status: (modelData.reachable ? "Connected" : "Not nearby")
                    + (modelData.reachable && modelData.charge >= 0 ? " · " + modelData.charge + "% battery" + (modelData.charging ? ", charging" : "") : "")
                    + (chosen && Phone.paired.length > 1 ? " · in use" : "")
                open: page.expanded === modelData.id
                onToggled: page.expanded = open ? "" : modelData.id
                actions: PillButton { visible: !prow.chosen; text: "Use this one"; onClicked: Config.set("phone", "device", prow.modelData.id) }
                SettingsFacts { items: [["Address", prow.modelData.address], ["Device ID", prow.modelData.id]] }
                SettingRow {
                    label: "Unpair"
                    hint: "Stops sharing with it; pair again to use it here"
                    PillButton { text: "Unpair"; onClicked: Phone.unpair(prow.modelData.id) }
                }
            }
        }
    }

    SettingGroup {
        title: "Nearby"
        visible: Phone.enabled && Phone.daemon
        SettingRow {
            label: "Look for phones"
            hint: Phone.searching ? "Searching…" : page.d?.reachable ? "To add another phone or tablet, open KDE Connect on it, on the same Wi-Fi"
                : "Open KDE Connect on the phone, on the same Wi-Fi. A firewall must let ports 1714–1764 (TCP and UDP) through; the user guide has the commands."
            RefreshButton { busy: Phone.searching; onClicked: Phone.search() }
        }
        Repeater {
            model: ScriptModel { values: Phone.nearby; objectProp: "id" }
            SettingsDeviceRow {
                id: near
                required property var modelData
                readonly property bool pending: modelData.asks || modelData.requested
                glyph: page.glyphFor(modelData.type)
                title: modelData.name
                status: modelData.asks ? "Wants to pair" + (modelData.key ? ". Accept only if it shows " + modelData.key : "")
                    : modelData.requested ? "Accept on the phone" + (modelData.key ? " if it shows " + modelData.key : "") : "Not paired"
                open: page.expanded === modelData.id
                onToggled: page.expanded = open ? "" : modelData.id
                actions: [
                    PillButton { visible: near.pending; text: near.modelData.asks ? "Refuse" : "Cancel"; onClicked: Phone.answer(near.modelData.id, "cancelPairing") },
                    PillButton { visible: near.modelData.asks; text: "Accept"; primary: true; onClicked: Phone.answer(near.modelData.id, "acceptPairing") },
                    PillButton { visible: !near.pending; text: "Pair"; onClicked: Phone.pair(near.modelData.id) }
                ]
                SettingsFacts { items: [["Address", near.modelData.address], ["Device ID", near.modelData.id]] }
            }
        }
    }

    SettingGroup {
        title: "Shared with this computer"
        visible: Phone.enabled && page.d !== null
        SettingRow {
            label: "Notifications"
            hint: "The phone's notifications show up here, with Do Not Disturb and Focus applied"
            Toggle { checked: page.d?.notifications ?? false; enabled: Phone.ready; onToggled: on => Phone.setPlugin("notifications", on) }
        }
        SettingRow {
            label: "Clipboard"
            hint: "Copy on one, paste on the other"
            Toggle { checked: page.d?.clipboard ?? false; enabled: Phone.ready; onToggled: on => Phone.setPlugin("clipboard", on) }
        }
        SettingRow {
            label: "Remote"
            hint: "The phone plays, pauses and skips music and video on this computer. The phone's own player shows in the Control Center."
            Toggle { checked: page.d?.remote ?? false; enabled: Phone.ready; onToggled: on => Phone.setPlugin("remote", on) }
        }
    }
}
