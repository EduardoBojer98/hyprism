import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts
import "Nmcli.js" as Nmcli

// VPN & Connection: the VPNs NetworkManager knows (on, off, add from a file, remove), this computer's address and DNS
// on the network it is on, a hotspot, and how much data went through since the start. Everything goes through nmcli.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    readonly property string hotspotName: "Hyprism hotspot"
    property var all: []            // Nmcli.connections: { name, uuid, type, active, device }
    property var facts: ({})        // the picked connection's own settings (ipv4.*)
    property var live: ({})         // what its device has now (address, router, DNS)
    property string note: ""        // what went wrong or just happened, under the group it belongs to
    property string noteFor: ""     // vpn | ip | hotspot
    property bool noteBad: false
    property string removing: ""    // the VPN whose Remove waits for a second click

    readonly property var vpns: all.filter(c => c.type === "vpn" || c.type === "wireguard")
    readonly property var links: all.filter(c => c.active && c.name !== hotspotName && (c.type === "802-11-wireless" || c.type === "802-3-ethernet"))
    readonly property var hotspot: all.find(c => c.name === hotspotName && c.active) ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    property string pickedUuid: ""
    readonly property var link: links.find(c => c.uuid === pickedUuid) ?? links[0] ?? null
    onLinkChanged: Qt.callLater(read)   // after the command below has the new one

    readonly property var plain: ({ LC_ALL: "C.UTF-8", LANGUAGE: "" })
    function refresh() { if (!list.running) list.running = true }
    function read() { if (link && !detail.running) detail.running = true }
    // one change at a time; what nmcli says when it fails is shown under the group
    function run(about, args, done, then) {
        if (work.running) return
        noteFor = about; note = "Working…"; noteBad = false
        work.done = done; work.then = then ?? null
        work.command = ["nmcli"].concat(args)
        work.running = true
    }
    function say(about, text, bad) { noteFor = about; note = text; noteBad = bad }
    function hint(about, otherwise) { return noteFor === about && note !== "" ? note : otherwise }

    Component.onCompleted: refresh()
    Connections { target: SettingsApp; function onOpenChanged() { if (SettingsApp.open) page.refresh() } }
    // something connected or went away: look again
    readonly property string changes: Networking.devices.values.map(d => d.name + d.connected).join()
    onChangesChanged: refresh()

    Process {
        id: list
        environment: page.plain
        command: ["nmcli", "-t", "-f", "NAME,UUID,TYPE,ACTIVE,DEVICE", "connection", "show"]
        stdout: StdioCollector { onStreamFinished: { page.all = Nmcli.connections(text); Qt.callLater(page.read) } }
    }
    Process {
        id: detail
        environment: page.plain
        command: ["sh", "-c", 'nmcli -t -f ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns,ipv4.ignore-auto-dns connection show uuid "$1"; echo; nmcli -t -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS device show "$2"',
                  "sh", page.link?.uuid ?? "", page.link?.device ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const b = Nmcli.blocks(text)
                page.facts = b.find(o => o["ipv4.method"]) ?? {}
                page.live = b.find(o => o["IP4.ADDRESS"]) ?? {}
                page.fillIp()
            }
        }
    }
    Process {
        id: work
        property string done
        property var then: null
        environment: page.plain
        stderr: StdioCollector { id: workErr }
        onExited: code => {
            const bad = workErr.text.trim().replace(/^Error: /, "").split("\n")[0]
            page.noteBad = code !== 0
            page.note = code === 0 ? work.done : /secret|password/i.test(bad) ? "It needs a user name or password: add it with Details" : bad || "That didn't work"
            const next = code === 0 ? work.then : null
            work.then = null
            if (next) next()
            page.refresh()
        }
    }

    // ---- VPN
    Process {
        id: picker
        command: ["zenity", "--file-selection", "--title=Add a VPN", "--filename=" + Quickshell.env("HOME") + "/Downloads/", "--file-filter=VPN files | *.ovpn *.conf"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) page.add(text.trim()) }
    }
    // WireGuard files end in .conf and have an [Interface] part; the rest is OpenVPN. NetworkManager connects a new
    // WireGuard VPN at once, so it is switched off again: you turn it on.
    Process {
        id: importer
        environment: page.plain
        stdout: StdioCollector { id: importOut }
        stderr: StdioCollector { id: importErr }
        onExited: code => {
            const name = importOut.text.trim().split("\n").pop()
            page.say("vpn", code === 0 ? "Added " + name + ". Turn it on when you need it" : importErr.text.trim().split("\n").pop().replace(/^Error: /, "") || "That file isn't a VPN", code !== 0)
            page.refresh()
        }
    }
    function add(file) {
        say("vpn", "Adding…", false)
        importer.command = ["sh", "-c", `
type=openvpn; grep -qi '^\\[Interface\\]' -- "$1" && type=wireguard
out=$(nmcli connection import type "$type" file "$1") || exit 1
id=$(printf '%s' "$out" | grep -oE '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}' | head -1)
nmcli connection modify uuid "$id" connection.autoconnect no
nmcli connection down uuid "$id" >/dev/null 2>&1
nmcli -g connection.id connection show uuid "$id"`, "sh", file]
        importer.running = true
    }

    SettingGroup {
        title: "VPN"
        Repeater {
            model: page.vpns
            SettingRow {
                id: vpn
                required property var modelData
                label: modelData.name
                hint: (modelData.type === "wireguard" ? "WireGuard" : "OpenVPN") + (modelData.active ? " · On: your traffic goes through it" : "")
                PillButton { text: "Details"; Accessible.name: "Details of " + vpn.label; onClicked: Quickshell.execDetached(["nm-connection-editor", "--edit", vpn.modelData.uuid]) }
                PillButton {
                    text: page.removing === vpn.modelData.uuid ? "Remove for good" : "Remove"
                    Accessible.name: text + " " + vpn.label
                    onClicked: {
                        if (page.removing !== vpn.modelData.uuid) { page.removing = vpn.modelData.uuid; return }
                        page.removing = ""
                        page.run("vpn", ["connection", "delete", "uuid", vpn.modelData.uuid], vpn.label + " was removed")
                    }
                }
                Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: vpn.modelData.active
                    accessibleName: vpn.label
                    onToggled: on => page.run("vpn", ["--wait", "30", "connection", on ? "up" : "down", "uuid", vpn.modelData.uuid], on ? "Connected to " + vpn.label : vpn.label + " is off")
                }
            }
        }
        SettingRow {
            label: page.vpns.length ? "Add another" : "Add a VPN"
            hint: page.hint("vpn", "The file your work or VPN service gives you: .ovpn (OpenVPN) or .conf (WireGuard)")
            PillButton { text: "From file…"; enabled: !importer.running && !picker.running; onClicked: picker.running = true }
        }
    }

    // ---- address and DNS
    readonly property var dnsSets: [["", "Automatic"], ["1.1.1.1 1.0.0.1", "Cloudflare"], ["8.8.8.8 8.8.4.4", "Google"], ["9.9.9.9 149.112.112.112", "Quad9"]]
    readonly property string dnsNow: facts["ipv4.ignore-auto-dns"] === "yes" || facts["ipv4.method"] === "manual" ? Nmcli.words(facts["ipv4.dns"]) : ""
    readonly property int dnsIndex: dnsSets.findIndex(d => d[0] === dnsNow)
    property bool ownDns: false
    property bool fixed: false
    function fillIp() {
        fixed = facts["ipv4.method"] === "manual"
        ownDns = dnsIndex < 0
        addressField.text = facts["ipv4.addresses"] || live["IP4.ADDRESS"] || ""
        routerField.text = facts["ipv4.gateway"] || live["IP4.GATEWAY"] || ""
        dnsField.text = dnsNow
    }
    // "reapply" changes the connection without dropping it
    function change(args, done) {
        const dev = link.device
        run("ip", ["connection", "modify", "uuid", link.uuid].concat(args), "Saving…", () => Qt.callLater(() => run("ip", ["device", "reapply", dev], done)))
    }
    function setDns(servers) {
        if (servers === "" && fixed) servers = routerField.text   // a fixed address gets no DNS from the network: ask the router
        change(["ipv4.dns", servers, "ipv4.ignore-auto-dns", servers === "" ? "no" : "yes", "ipv6.ignore-auto-dns", servers === "" ? "no" : "yes"],
               servers === "" ? "DNS comes from the network" : "Using " + servers.split(" ")[0])
    }
    function setFixed() {
        change(["ipv4.method", "manual", "ipv4.addresses", addressField.text.trim(), "ipv4.gateway", routerField.text.trim(),
                "ipv4.dns", dnsNow || routerField.text.trim()], "This computer keeps " + addressField.text.trim())
    }
    function setAutomatic() {
        change(["ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", ""].concat(dnsNow === facts["ipv4.gateway"] ? ["ipv4.dns", "", "ipv4.ignore-auto-dns", "no"] : []), "The network gives the address")
    }

    SettingGroup {
        title: "This connection"
        visible: page.link !== null
        SettingRow {
            label: page.link?.name ?? ""
            hint: page.hint("ip", (page.link?.type === "802-3-ethernet" ? "Wired" : "Wi-Fi") + " · " + (page.live["IP4.ADDRESS"] ?? "no address yet"))
            Dropdown {
                visible: page.links.length > 1
                width: 200
                accessibleName: "Connection"
                options: page.links.map(c => c.name)
                current: page.link?.name ?? ""
                onPicked: v => page.pickedUuid = page.links.find(c => c.name === v).uuid
            }
        }
        SettingRow {
            label: "DNS"
            hint: "The service that finds websites by name. Another one can be faster or block bad sites"
            Choice {
                options: page.dnsSets.map(d => d[1]).concat(["Your own"])
                index: page.ownDns ? page.dnsSets.length : page.dnsIndex
                onPicked: i => { page.ownDns = i === page.dnsSets.length; if (!page.ownDns) page.setDns(page.dnsSets[i][0]) }
            }
        }
        SettingRow {
            visible: page.ownDns
            label: "Your DNS servers"
            hint: "One or two addresses, with a space between"
            TextField {
                id: dnsField
                width: 220
                placeholder: "192.168.1.2 1.1.1.1"
                accessibleName: "DNS servers"
                invalid: text !== "" && !Nmcli.words(text).split(" ").every(Nmcli.ipv4)
                onAccepted: useDns.clicked()
            }
            PillButton { id: useDns; text: "Use"; enabled: dnsField.text.trim() !== "" && !dnsField.invalid; onClicked: if (enabled) page.setDns(Nmcli.words(dnsField.text)) }
        }
        SettingRow {
            label: "Address"
            hint: page.fixed ? "Fixed: this computer always asks for the same one" : "The network gives this computer an address"
            Choice {
                options: ["Automatic", "Fixed"]
                index: page.fixed ? 1 : 0
                onPicked: i => { page.fixed = i === 1; if (i === 0 && page.facts["ipv4.method"] === "manual") page.setAutomatic() }
            }
        }
        SettingRow {
            visible: page.fixed
            label: "Address and router"
            hint: "Pick an address your router doesn't give to something else"
            TextField { id: addressField; width: 160; placeholder: "192.168.1.50/24"; accessibleName: "Address"; invalid: !Nmcli.cidr(text) }
            TextField { id: routerField; width: 130; placeholder: "192.168.1.1"; accessibleName: "Router"; invalid: !Nmcli.ipv4(text) }
            PillButton { text: "Use"; enabled: !addressField.invalid && !routerField.invalid; onClicked: page.setFixed() }
        }
    }

    // ---- hotspot
    SettingGroup {
        title: "Hotspot"
        visible: page.wifi !== null
        SettingRow {
            label: "Share this computer's internet"
            hint: page.hint("hotspot", page.hotspot ? "On. Phones and other computers can join it"
                : page.link?.type === "802-11-wireless" ? "Uses the Wi-Fi card, so this computer leaves " + page.link.name + " meanwhile. Best with a cable"
                : "Other devices join this computer's own Wi-Fi network")
            TextField { id: spotName; visible: !page.hotspot; width: 150; text: "Hyprism"; placeholder: "Name"; accessibleName: "Hotspot name"; invalid: text.trim() === "" || text.length > 32 }
            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                enabled: !work.running && Networking.wifiEnabled && !spotName.invalid
                checked: page.hotspot !== null
                onToggled: on => on ? page.run("hotspot", ["device", "wifi", "hotspot", "ifname", page.wifi.name, "con-name", page.hotspotName, "ssid", spotName.text.trim()], "")
                                    : page.run("hotspot", ["connection", "down", "uuid", page.hotspot.uuid], "")
            }
        }
        Loader {   // its password and the code to scan
            active: page.hotspot !== null && SettingsApp.open
            visible: active
            Layout.fillWidth: true
            sourceComponent: ColumnLayout { SettingsWifiShare { device: page.hotspot?.device ?? "" } }
        }
    }

    // ---- data used: the kernel's counters start at zero with the computer
    property var used: []           // [name, received, sent]
    Process {
        id: counters
        command: ["sh", "-c", 'for d in /sys/class/net/*; do [ -e "$d/device" ] && echo "${d##*/} $(cat "$d/statistics/rx_bytes") $(cat "$d/statistics/tx_bytes")"; done']
        stdout: StdioCollector { onStreamFinished: page.used = text.trim().split("\n").map(l => l.split(" ")).filter(l => l.length === 3 && Number(l[1]) + Number(l[2]) > 0) }
    }
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: SettingsApp.open; onTriggered: counters.running = true }
    function size(n) { n = Number(n); const u = ["B", "KB", "MB", "GB", "TB"]; let i = 0; while (n >= 1000 && i < 4) { n /= 1000; i++ } return (n < 10 && i > 1 ? n.toFixed(1) : Math.round(n)) + " " + u[i] }
    SettingGroup {
        title: "Data used since the computer started"
        visible: page.used.length > 0
        Repeater {
            model: page.used
            SettingRow {
                required property var modelData
                label: page.wifi?.name === modelData[0] ? "Wi-Fi" : "Wired" + (page.used.length > 2 ? " · " + modelData[0] : "")
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: page.size(modelData[1]) + " received  ·  " + page.size(modelData[2]) + " sent"
                    color: Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } }
                }
            }
        }
    }

    SettingGroup {
        SettingRow {
            label: "Everything else"
            hint: "Hidden networks, company sign-ins, proxies and routes, in the full connection editor"
            PillButton { text: "Open editor"; onClicked: Quickshell.execDetached(["nm-connection-editor"]) }
        }
    }
}
