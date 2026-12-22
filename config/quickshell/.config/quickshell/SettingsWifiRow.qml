import Quickshell
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

// One Wi-Fi network on the Network page: join or disconnect, its password when it needs one, and its details.
SettingsDeviceRow {
    id: wr
    required property var modelData          // a WifiNetwork
    required property var host               // SettingsPageNetwork
    readonly property string ssid: modelData?.name ?? ""
    readonly property bool connected: modelData?.connected ?? false
    readonly property bool known: modelData?.known ?? false
    readonly property bool changing: modelData?.stateChanging ?? false
    readonly property int security: modelData?.security ?? WifiSecurityType.Unknown
    readonly property bool secured: security !== WifiSecurityType.Open && security !== WifiSecurityType.Owe
    // a user name or certificate, not just a password: NetworkManager's editor sets these up
    readonly property bool enterprise: [WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap,
                                        WifiSecurityType.DynamicWep, WifiSecurityType.Leap].includes(security)
    readonly property int minLength: security === WifiSecurityType.StaticWep ? 5 : 8
    readonly property int signal: Math.round((modelData?.signalStrength ?? 0) * 100)
    readonly property var ap: host.aps[ssid] ?? null
    readonly property var profile: host.profiles.find(p => p["802-11-wireless.ssid"] === ssid) ?? null
    readonly property bool asking: host.asking === ssid
    readonly property string failure: connected ? "" : host.failures[ssid] ?? ""

    glyph: signal > 66 ? "\u{F0928}" : signal > 33 ? "\u{F0925}" : "\u{F091F}"
    title: ssid
    selected: connected
    warn: !changing && (failure !== "" || (connected && host.offline))
    tail: secured ? "\u{F033E}" : ""
    open: host.expanded === ssid
    onToggled: { host.expanded = open ? "" : ssid; host.asking = "" }
    status: changing ? (connected ? "Disconnecting…" : "Connecting…")
        : failure !== "" ? failure
        : [connected ? host.online : known ? "Saved" : "", signal > 66 ? "Strong signal" : signal > 33 ? "Fair signal" : "Weak signal",
           ap?.band, secured ? "" : "No password"].filter(x => x).join(" · ")
    onAskingChanged: if (asking) Qt.callLater(() => psk.forceActiveFocus()); else { psk.text = ""; show.on = false }

    function join() {
        if (connected) { modelData.disconnect(); return }
        if (enterprise && !known) { Quickshell.execDetached(["nm-connection-editor", "--create", "--type=802-11-wireless"]); return }
        host.clearFailure(ssid)
        if (known || !secured) modelData.connect()
        else { host.expanded = ssid; host.asking = ssid }
    }
    function joinWith() {
        if (psk.text.length < minLength) return
        host.clearFailure(ssid)
        modelData.connectWithPsk(psk.text)
        host.asking = ""
    }
    Connections {
        target: wr.modelData
        function onConnectionFailed(reason) {
            const lost = reason === ConnectionFailReason.WifiNetworkLost
            host.setFailure(wr.ssid, lost ? "Lost the network. Move closer and try again."
                                          : "Couldn't connect" + (wr.secured && !wr.enterprise ? ". Check the password." : ""))
            if (!lost && wr.secured && !wr.enterprise) { host.expanded = wr.ssid; host.asking = wr.ssid }
        }
    }

    actions: PillButton {
        text: wr.connected ? "Disconnect" : wr.enterprise && !wr.known ? "Set up…" : "Join"
        enabled: !wr.changing
        onClicked: wr.join()
    }

    RowLayout {   // the password, under the network it is for
        visible: wr.asking
        Layout.fillWidth: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        Layout.topMargin: 4
        Layout.bottomMargin: 8
        spacing: 8
        TextField {
            id: psk
            Layout.fillWidth: true
            Layout.maximumWidth: 320
            placeholder: "Password"
            accessibleName: "Password for " + wr.ssid
            Component.onCompleted: if (wr.asking) { text = wr.host.typed; forceActiveFocus() }   // back after dropping out of a scan
            onTextChanged: if (wr.asking) wr.host.typed = text
            echoMode: show.on ? TextInput.Normal : TextInput.Password
            onAccepted: wr.joinWith()
            Keys.onEscapePressed: host.asking = ""
        }
        PillButton { id: show; property bool on: false; text: on ? "Hide" : "Show"; onClicked: on = !on }
        PillButton { text: "Cancel"; onClicked: host.asking = "" }
        PillButton { text: "Join"; primary: true; enabled: psk.text.length >= wr.minLength; onClicked: wr.joinWith() }
    }

    SettingsFacts {
        readonly property var ip: wr.connected ? host.addresses[host.wifi?.name] ?? null : null
        items: [
            ["IP address", ip?.["IP4.ADDRESS"]], ["Router", ip?.["IP4.GATEWAY"]], ["DNS", ip?.["IP4.DNS"]], ["IPv6 address", ip?.["IP6.ADDRESS"]],
            ["Signal", wr.signal + "%"],
            ["Channel", wr.ap ? wr.ap.channel + " · " + wr.ap.band + " · " + wr.ap.width + " wide" : ""],
            ["Top speed", wr.ap?.rate], ["Security", wr.ap ? wr.ap.security || "None" : ""],
            ["Access point", wr.ap?.bssid], ["MAC address", ip?.["GENERAL.HWADDR"]],
        ]
    }
    SettingRow {
        visible: wr.profile !== null
        label: "Join automatically"
        hint: "When this network is in range"
        Toggle {
            checked: wr.profile?.["connection.autoconnect"] === "yes"
            onToggled: v => host.edit(["connection", "modify", "uuid", wr.profile["connection.uuid"], "connection.autoconnect", v ? "yes" : "no"])
        }
    }
    SettingRow {
        visible: wr.connected && !wr.enterprise
        label: "Share this network"
        hint: "Its password, and a code to scan with a phone"
        PillButton { text: host.sharing ? "Hide" : "Show"; onClicked: host.sharing = !host.sharing }
    }
    Loader {
        active: wr.connected && wr.open && host.sharing && SettingsApp.open
        visible: active
        Layout.fillWidth: true
        sourceComponent: ColumnLayout { SettingsWifiShare { device: host.wifi?.name ?? "" } }
    }
    SettingRow {
        visible: wr.known
        label: "Forget this network"
        hint: "Removes its saved password from this computer"
        PillButton { text: "Forget"; onClicked: wr.modelData.forget() }
    }
}
