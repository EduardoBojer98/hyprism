import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts
import "Audio.js" as Audio

// Bluetooth: on/off, being visible, your devices (connect, rename, forget), and a search for new ones to pair.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property bool on: adapter?.enabled ?? false
    readonly property bool searching: adapter?.discovering ?? false
    readonly property var mine: devices.filter(d => d.paired).sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
    readonly property var found: devices.filter(d => !d.paired)
    readonly property var named: found.filter(d => d.deviceName).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var unnamed: found.filter(d => !d.deviceName)   // only an address: mostly beacons and other people's things
    property bool showUnnamed: false

    property string expanded          // the open row: a device's address
    property var failures: ({})       // address -> what went wrong
    function setFailure(d, text) { failures = Object.assign({}, failures, { [d.address]: text }) }

    // ---- searching: 30 s at a time, and never after Settings closes -----------------------------------
    function search(start) {
        if (!on) return
        if (adapter.discovering !== start) adapter.discovering = start
        if (start) stopSearch.restart(); else stopSearch.stop()
    }
    Timer { id: stopSearch; interval: 30000; onTriggered: page.search(false) }
    // opening the page searches by itself, unless something is connected: a search can make its sound stutter
    readonly property bool live: SettingsApp.open && on
    function arrive() { if (live && !devices.some(d => d.connected)) search(true) }
    onLiveChanged: if (live) arrive(); else if (on) search(false)
    Component.onCompleted: arrive()
    Component.onDestruction: if (stopSearch.running) search(false)

    // ---- connecting and pairing: bluez only says how it ended through the device's state ---------------
    property var linking: null
    property var pairing: null
    function link(d) { setFailure(d, ""); linking = d; d.connect() }
    function pair(d) { setFailure(d, ""); search(false); pairing = d; d.trusted = true; d.pair() }
    Connections {
        target: page.linking
        function onStateChanged() {
            const d = page.linking
            if (d.state === BluetoothDeviceState.Connected) page.linking = null
            else if (d.state === BluetoothDeviceState.Disconnected) { page.linking = null; page.setFailure(d, "Couldn't connect. Is it on and nearby?") }
        }
    }
    Connections {
        target: page.pairing
        function onPairedChanged() { const d = page.pairing; if (d.paired) { page.pairing = null; page.link(d) } }   // paired: use it right away
        function onPairingChanged() { if (!page.pairing.pairing) pairEnd.restart() }
    }
    Timer {   // "paired" can arrive just after "pairing" ends
        id: pairEnd
        interval: 500
        onTriggered: { const d = page.pairing; page.pairing = null; if (d && !d.paired) page.setFailure(d, "Couldn't pair. Put it in pairing mode and try again.") }
    }

    // the sound modes of connected headphones, from PipeWire's PulseAudio side
    property string cards: "[]"
    function modesOf(address) { return Audio.modes(cards, address) }
    readonly property string linked: mine.filter(d => d.connected).map(d => d.address).join()
    onLinkedChanged: soon.restart()
    onExpandedChanged: soon.restart()
    Timer { id: soon; interval: 800; running: true; onTriggered: if (page.linked !== "") cardList.running = true }   // the sound card shows up a moment after the device
    Process { id: cardList; command: ["pactl", "-f", "json", "list", "cards"]; environment: ({ LC_ALL: "C.UTF-8", LANGUAGE: "" }); stdout: StdioCollector { onStreamFinished: page.cards = text } }
    Process { id: setMode; onExited: soon.restart() }

    function kind(icon) {
        return ({ "audio-headset": "Headset", "audio-headphones": "Headphones", "audio-card": "Speaker", "input-mouse": "Mouse", "input-keyboard": "Keyboard",
                  "input-gaming": "Game controller", "input-tablet": "Drawing tablet", "phone": "Phone", "computer": "Computer", "camera-photo": "Camera", "printer": "Printer" })[icon] ?? ""
    }

    SettingGroup {
        SettingRow {
            label: "Bluetooth"
            hint: !page.adapter ? "No Bluetooth adapter found"
                : page.adapter.state === BluetoothAdapterState.Enabling ? "Turning on…"
                : page.on ? "" : "Off: turn it on to connect headphones, keyboards, mice and more"
            Toggle { checked: page.on; onToggled: v => Sys.setBluetooth(v) }
        }
        SettingRow {
            visible: page.on
            label: "Visible to other devices"
            hint: "To pair from a phone or another computer. They see \"" + (page.adapter?.name ?? "") + "\""
                + (page.adapter?.discoverableTimeout ? " for " + Math.round(page.adapter.discoverableTimeout / 60) + " minutes" : "")
            Toggle { checked: page.adapter?.discoverable ?? false; onToggled: v => { if (v) page.adapter.pairable = true; page.adapter.discoverable = v } }
        }
    }

    SettingGroup {
        title: "My devices"
        visible: page.adapter !== null && (page.on || page.mine.length > 0)
        SettingRow { visible: page.mine.length === 0; label: "No paired devices yet"; hint: "Put a device in pairing mode and pick it below" }
        Repeater {
            model: ScriptModel { values: page.mine }
            SettingsDeviceRow {
                id: dev
                required property var modelData
                readonly property bool connected: modelData?.connected ?? false
                readonly property int state: modelData?.state ?? BluetoothDeviceState.Disconnected
                readonly property bool changing: state === BluetoothDeviceState.Connecting || state === BluetoothDeviceState.Disconnecting
                readonly property string failure: connected || changing ? "" : page.failures[modelData?.address] ?? ""
                readonly property int charge: modelData?.batteryAvailable ? Math.round(modelData.battery * 100) : -1
                readonly property string address: modelData?.address ?? ""
                glyph: Sys.btGlyph(modelData?.icon)
                title: modelData?.name ?? ""
                selected: connected
                warn: failure !== "" || (charge >= 0 && charge <= 15)
                tail: Phone.battGlyph({ charge: charge, charging: false })
                status: !page.on ? "Connects when Bluetooth is on"
                    : state === BluetoothDeviceState.Connecting ? "Connecting…" : state === BluetoothDeviceState.Disconnecting ? "Disconnecting…"
                    : failure !== "" ? failure
                    : (connected ? "Connected" : "Not connected") + (charge >= 0 ? " · " + charge + "% battery" : "")
                open: page.expanded === address
                onToggled: page.expanded = open ? "" : address
                actions: PillButton {
                    text: dev.connected ? "Disconnect" : "Connect"
                    enabled: page.on && !dev.changing
                    onClicked: dev.connected ? dev.modelData.disconnect() : page.link(dev.modelData)
                }

                SettingsFacts {
                    items: [["Type", page.kind(dev.modelData?.icon)], ["Battery", dev.charge >= 0 ? dev.charge + "%" : ""],
                            ["Own name", dev.modelData?.deviceName !== dev.title ? dev.modelData?.deviceName : ""], ["Address", dev.address]]
                }
                SettingRow {   // headphones: great sound, or a microphone too with worse sound
                    visible: dev.connected && page.modesOf(dev.address).length > 1
                    label: "Sound mode"
                    hint: "Calls need the microphone, which makes everything else sound worse"
                    Dropdown {
                        width: 240
                        accessibleName: "Sound mode"
                        readonly property var modes: page.modesOf(dev.address)
                        options: modes.map(m => m.name)
                        current: modes.find(m => m.on)?.name ?? ""
                        onPicked: v => { setMode.command = ["pactl", "set-card-profile", Audio.card(dev.address), modes.find(m => m.name === v).id]; setMode.running = true }
                    }
                }
                SettingRow {
                    label: "Name"
                    hint: "What this computer calls it"
                    TextField {
                        id: nameField
                        width: 200
                        text: dev.title
                        placeholder: dev.modelData?.deviceName ?? ""
                        accessibleName: "Name"
                        onAccepted: rename.clicked()
                    }
                    PillButton { id: rename; text: "Rename"; enabled: nameField.text !== dev.title; onClicked: if (enabled) dev.modelData.name = nameField.text.trim() }   // empty: its own name again
                }
                SettingRow {
                    label: "Connect automatically"
                    hint: "The device may connect by itself when it is on and nearby"
                    Toggle { checked: dev.modelData?.trusted ?? false; onToggled: v => dev.modelData.trusted = v }
                }
                SettingRow {
                    label: "Forget this device"
                    hint: "Pair it again to use it here"
                    PillButton { text: "Forget"; onClicked: dev.modelData.forget() }
                }
            }
        }
    }

    SettingGroup {
        title: "Nearby"
        visible: page.on
        SettingRow {
            label: "Look for new devices"
            hint: page.searching ? "Put your device in pairing mode; it shows up here within a few seconds"
                : page.named.length === 0 ? "Nothing found. Put your device in pairing mode, then search again." : "Search stopped"
            RefreshButton {
                busy: page.searching
                canStop: true
                text: "Search"
                busyText: "Stop"
                onClicked: page.search(!page.searching)
            }
        }
        Repeater {
            model: ScriptModel { values: page.showUnnamed ? page.named.concat(page.unnamed) : page.named }
            SettingsDeviceRow {
                id: near
                required property var modelData
                readonly property string address: modelData?.address ?? ""
                readonly property bool busy: modelData?.pairing ?? false
                readonly property string failure: busy ? "" : page.failures[address] ?? ""
                glyph: Sys.btGlyph(modelData?.icon)
                title: modelData?.name ?? ""
                warn: failure !== ""
                status: busy ? "Pairing… accept on the device if it asks" : failure || page.kind(modelData?.icon) || "Ready to pair"
                open: page.expanded === address
                onToggled: page.expanded = open ? "" : address
                actions: PillButton {
                    text: near.busy ? "Cancel" : "Pair"
                    onClicked: near.busy ? near.modelData.cancelPair() : page.pair(near.modelData)
                }
                SettingsFacts { items: [["Type", page.kind(near.modelData?.icon)], ["Address", near.address]] }
            }
        }
        SettingRow {
            visible: page.unnamed.length > 0
            label: page.unnamed.length === 1 ? "1 device without a name" : page.unnamed.length + " devices without a name"
            hint: "Beacons, and things that aren't in pairing mode"
            PillButton { text: page.showUnnamed ? "Hide" : "Show"; onClicked: page.showUnnamed = !page.showUnnamed }
        }
    }
}
