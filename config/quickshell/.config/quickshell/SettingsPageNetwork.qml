import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts
import "Nmcli.js" as Nmcli

// Wi-Fi & Network: what is connected and whether the internet answers, networks in range with a refresh, saved ones.
// Quickshell.Networking gives the live state and does the joining; nmcli adds what it doesn't have (addresses,
// channels, automatic joining, saved networks out of range) and the refresh.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.filter(d => d.type === DeviceType.Wired)
    readonly property var networks: Networking.wifiEnabled ? (wifi?.networks.values ?? []).filter(n => n.name) : []
    readonly property var current: networks.filter(n => n.connected)
    // saved ones first, then by signal in three steps, so rows don't swap places at every small change
    readonly property var others: networks.filter(n => !n.connected)
        .sort((a, b) => b.known - a.known || step(b) - step(a) || a.name.localeCompare(b.name))
    readonly property var away: profiles.filter(p => p["802-11-wireless.ssid"] && !networks.some(n => n.name === p["802-11-wireless.ssid"]))
    function step(n) { return n.signalStrength > 0.66 ? 2 : n.signalStrength > 0.33 ? 1 : 0 }

    readonly property bool portal: Networking.connectivity === NetworkConnectivity.Portal
    readonly property bool offline: portal || Networking.connectivity === NetworkConnectivity.None || Networking.connectivity === NetworkConnectivity.Limited
    readonly property string online: portal ? "Connected, sign-in needed" : offline ? "Connected, no internet" : "Connected"

    property string expanded         // the open row: a network's name or "wired:<device>"
    property string asking           // the network whose password is being typed
    property string typed            // that password: kept here, as a network can drop out of a scan for a moment
    onAskingChanged: typed = ""
    property bool sharing: false
    property var failures: ({})      // network name -> what went wrong
    function setFailure(name, text) { failures = Object.assign({}, failures, { [name]: text }) }
    function clearFailure(name) { setFailure(name, "") }
    onExpandedChanged: sharing = false

    property var aps: ({})           // network name -> its access point (Nmcli.accessPoints)
    property var addresses: ({})     // device name -> its addresses
    property var profiles: []        // saved Wi-Fi networks
    property var scanned: null       // when the last refresh ended
    readonly property var plain: ({ LC_ALL: "C.UTF-8", LANGUAGE: "" })

    function refresh() {
        if (Networking.canCheckConnectivity) Networking.checkConnectivity()
        reload.restart()
        if (!scan.running && wifi && Networking.wifiEnabled) scan.running = true
    }
    function edit(args) { if (!editor.running) { editor.command = ["nmcli"].concat(args); editor.running = true } }

    // the scanner runs only while Settings is on screen (Settings keeps its page when it closes)
    readonly property bool live: SettingsApp.open && Networking.wifiEnabled && wifi !== null
    onLiveChanged: { if (wifi) wifi.scannerEnabled = live || ControlCenter.open; if (live) refresh(); else asking = "" }
    Component.onCompleted: { if (wifi && live) wifi.scannerEnabled = true; refresh() }
    Component.onDestruction: if (wifi) wifi.scannerEnabled = false

    // networks came or went, or something connected: read the details again
    readonly property string changes: networks.map(n => n.name + n.known + n.connected).sort().join("\n") + wired.map(d => d.name + d.connected).join()
    onChangesChanged: reload.restart()
    Timer { id: reload; interval: 400; onTriggered: { if (SettingsApp.open) { details.running = true; if (!scan.running) list.running = true } } }

    readonly property var listArgs: ["nmcli", "-t", "-f", "IN-USE,SSID,BSSID,CHAN,FREQ,RATE,SIGNAL,BANDWIDTH,SECURITY", "device", "wifi", "list", "--rescan"]
    Process {   // waits until the scan is done
        id: scan
        command: page.listArgs.concat("yes")
        environment: page.plain
        stdout: StdioCollector { onStreamFinished: { page.aps = Nmcli.accessPoints(text); page.scanned = new Date() } }
    }
    Process {
        id: list
        command: page.listArgs.concat("no")
        environment: page.plain
        stdout: StdioCollector { onStreamFinished: page.aps = Nmcli.accessPoints(text) }
    }
    Process {
        id: details
        environment: page.plain
        command: ["sh", "-c", `
nmcli -t -f GENERAL.DEVICE,GENERAL.HWADDR,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS device show
echo; echo saved:; echo
ids=$(nmcli -t -f UUID,TYPE connection show | sed -n 's/:802-11-wireless$//p')
[ -z "$ids" ] || nmcli -t -f connection.uuid,connection.autoconnect,802-11-wireless.ssid connection show $ids`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [devices, saved] = text.split("\nsaved:\n")
                const by = {}
                for (const d of Nmcli.blocks(devices)) by[d["GENERAL.DEVICE"]] = d
                page.addresses = by
                page.profiles = Nmcli.blocks(saved ?? "").sort((a, b) => (a["802-11-wireless.ssid"] ?? "").localeCompare(b["802-11-wireless.ssid"] ?? ""))
            }
        }
    }
    Process { id: editor; onExited: reload.restart() }

    SettingGroup {
        SettingRow {
            label: "Wi-Fi"
            hint: !Networking.wifiHardwareEnabled ? "Turned off by the hardware switch / airplane mode"
                : !page.wifi && Networking.wifiEnabled ? "No Wi-Fi adapter found" : Networking.wifiEnabled ? "" : "Off: turn it on to see networks nearby"
            Toggle { checked: Networking.wifiEnabled; onToggled: v => Networking.wifiEnabled = v }
        }
    }

    SettingGroup {
        title: "Connected"
        visible: page.current.length > 0 || page.wired.length > 0
        SettingRow {
            visible: page.portal
            label: "This network wants you to sign in"
            hint: "Opens its sign-in page in your browser"
            PillButton { text: "Sign in"; primary: true; onClicked: Quickshell.execDetached(["xdg-open", "http://neverssl.com"]) }   // plain http, so the network can redirect it
        }
        Repeater {
            model: ScriptModel { values: page.wired }
            SettingsDeviceRow {
                id: cable
                required property var modelData
                readonly property string key: "wired:" + modelData.name
                readonly property var ip: page.addresses[modelData.name] ?? null
                glyph: "\u{F0200}"
                title: "Wired" + (page.wired.length > 1 ? " · " + modelData.name : "")
                selected: modelData.connected
                warn: modelData.connected && page.offline
                status: modelData.connected ? page.online + (modelData.linkSpeed ? " · " + modelData.linkSpeed + " Mbit/s" : "")
                    : modelData.hasLink ? "Cable plugged in, not connected" : "No cable"
                open: page.expanded === key
                onToggled: page.expanded = open ? "" : key
                SettingsFacts {
                    items: [["IP address", cable.ip?.["IP4.ADDRESS"]], ["Router", cable.ip?.["IP4.GATEWAY"]], ["DNS", cable.ip?.["IP4.DNS"]],
                            ["IPv6 address", cable.ip?.["IP6.ADDRESS"]], ["Device", cable.modelData.name], ["MAC address", cable.modelData.address]]
                }
            }
        }
        Repeater { model: ScriptModel { values: page.current } SettingsWifiRow { host: page } }
    }

    SettingGroup {
        title: "Networks in range"
        visible: page.wifi !== null && Networking.wifiEnabled
        SettingRow {
            label: "Look for networks"
            hint: scan.running ? "Searching…" : (page.others.length === 0 ? "No other networks found" : page.others.length === 1 ? "1 other network" : page.others.length + " other networks")
                + (page.scanned ? " · updated " + Sys.time(page.scanned) : "")
            RefreshButton { busy: scan.running; onClicked: page.refresh() }
        }
        Repeater { model: ScriptModel { values: page.others } SettingsWifiRow { host: page } }
    }

    SettingGroup {
        title: "Saved, not in range"
        visible: page.away.length > 0
        Repeater {
            model: page.away
            SettingRow {
                required property var modelData
                label: modelData["802-11-wireless.ssid"]
                hint: modelData["connection.autoconnect"] === "yes" ? "Joins by itself when in range" : "Joins only when you ask"
                PillButton { text: "Forget"; onClicked: page.edit(["connection", "delete", "uuid", modelData["connection.uuid"]]) }
            }
        }
    }

    SettingGroup {
        title: "Advanced"
        SettingRow {
            label: "VPN, hidden networks, static IP, DNS, hotspot"
            hint: "Opens NetworkManager's connection editor"
            PillButton { text: "Open"; onClicked: Quickshell.execDetached(["nm-connection-editor"]) }
        }
    }
}
