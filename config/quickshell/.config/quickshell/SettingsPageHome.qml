import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

// Home: this computer at a glance. What needs attention (updates, a full disk, a restart that is due…), the state of the
// things people look for first (each opens its page), the switches used most, and the settings you changed last.
ColumnLayout {
    id: page
    spacing: Theme.spaceXl

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    // ---- what this computer is, and the checks that need a command
    property var info: ({})
    Process {
        id: look
        running: true
        command: ["sh", "-c", 'echo "host=$(cat /etc/hostname 2>/dev/null)"; echo "model=$(cat /sys/class/dmi/id/product_family 2>/dev/null)"; '
            + 'echo "os=$(. /etc/os-release; echo $PRETTY_NAME)"; echo "disk=$(df --output=pcent / | tail -1 | tr -dc 0-9)"; '
            + 'echo "free=$(df -h --output=avail / | tail -1 | tr -d " ")"; '
            // a kernel update removes the running kernel's modules: new hardware may not work until a restart
            + '[ -d "/usr/lib/modules/$(uname -r)" ] || echo "restart=1"; '
            // Quickshell itself says when Qt has moved on without it
            + 'echo "qt=$(qs -p "$1" log 2>/dev/null | grep -m1 -oE "built against Qt [0-9.]+ but the system has updated to Qt [0-9.]+" | grep -oE "[0-9]+\\.[0-9]+\\.[0-9]+" | paste -sd" ")"', "sh", Quickshell.shellDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.trim().split("\n")) { const i = l.indexOf("="); o[l.slice(0, i)] = l.slice(i + 1).trim() }
                page.info = o
            }
        }
    }
    Component.onCompleted: Updates.refresh(false)
    Connections { target: SettingsApp; function onOpenChanged() { if (SettingsApp.open) look.running = true } }

    readonly property var bat: UPower.displayDevice
    readonly property bool hasBattery: UPower.devices.values.some(d => d.isLaptopBattery)
    readonly property int charge: Math.round((bat?.percentage ?? 0) * 100)
    readonly property var linked: (Bluetooth.defaultAdapter?.devices.values ?? []).filter(d => d.connected)
    readonly property var volume: Pipewire.defaultAudioSink?.audio ?? null

    // [title, why, button, what it does]
    readonly property var attention: {
        const out = [], qt = (info.qt ?? "").split(" ")
        if (hasBattery && UPower.onBattery && charge <= Config.battery.warnAt) out.push(["Battery at " + charge + "%", "Plug the computer in soon", "Battery", () => SettingsApp.show("power")])
        if (info.restart) out.push(["Restart to finish an update", "The system core was updated; some hardware may not work until then", "Restart…", () => PowerMenu.show()])
        if (Number(info.disk) >= 90) out.push(["The disk is " + info.disk + "% full", info.free + " left", "Installed Apps", () => SettingsApp.show("installed")])
        if (qt.length === 2) out.push(["The desktop needs a newer Quickshell", "Yours was made for Qt " + qt[0] + " and the system has " + qt[1] + ", which can make the desktop restart by itself", "Updates", () => SettingsApp.show("updates")])
        if (Updates.total > 0) out.push([Updates.total + (Updates.total === 1 ? " update" : " updates") + " waiting", Updates.summary, "Updates", () => SettingsApp.show("updates")])
        return out
    }

    // ---- the computer
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spaceL
        DeskPicture { Layout.preferredWidth: 176; Layout.preferredHeight: 104 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: page.info.host ?? ""; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontTitle; weight: Font.DemiBold } }
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: [page.info.model, page.info.os].filter(t => t).join("  ·  "); color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontLabel } }
            Text {
                visible: page.info.host !== undefined
                Layout.fillWidth: true; Layout.topMargin: Theme.spaceS
                text: page.attention.length === 0 ? "Everything is up to date" : page.attention.length === 1 ? "1 thing needs attention" : page.attention.length + " things need attention"
                color: page.attention.length ? Theme.text : Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.Medium }
            }
        }
    }

    SettingGroup {
        visible: page.attention.length > 0
        title: "Needs attention"
        Repeater {
            model: page.attention
            SettingRow {
                required property var modelData
                label: modelData[0]
                hint: modelData[1]
                PillButton { text: modelData[2]; onClicked: modelData[3]() }
            }
        }
    }

    // ---- the state of things: each opens its page
    GridLayout {
        id: tiles
        Layout.fillWidth: true
        columns: width >= 600 ? 3 : 2
        columnSpacing: Theme.spaceM
        rowSpacing: Theme.spaceM
        uniformCellWidths: true
        Repeater {
            model: [
                { page: "network", name: "Wi-Fi", glyph: Networking.wifiEnabled ? "\u{F05A9}" : "\u{F05AA}",
                  state: !Networking.wifiEnabled ? "Off" : Sys.wifi?.networks.values.find(n => n.connected)?.name ?? (Networking.connectivity === NetworkConnectivity.Full ? "Connected by cable" : "Not connected") },
                { page: "bluetooth", name: "Bluetooth", glyph: "\u{F00AF}",
                  state: !Bluetooth.defaultAdapter?.enabled ? "Off" : page.linked.length > 1 ? page.linked.length + " devices" : page.linked[0]?.name ?? "On, nothing connected" },
                { page: "sound", name: "Sound", glyph: page.volume?.muted ? "\u{F075F}" : "\u{F057E}",
                  state: !page.volume ? "No output" : page.volume.muted ? "Muted" : "Volume " + Math.round(page.volume.volume * 100) + "%" },
                { page: "displays", name: "Displays", glyph: "\u{F0379}",
                  state: Quickshell.screens.length === 1 ? Quickshell.screens[0].width + " × " + Quickshell.screens[0].height : Quickshell.screens.length + " screens" },
                { page: "power", name: page.hasBattery ? "Battery" : "Power", glyph: "\u{F0079}",
                  state: (page.hasBattery ? page.charge + "%" + (UPower.onBattery ? "" : ", plugged in") + "  ·  " : "") + ["Silent", "Balanced", "Performance"][PowerMode.profile] },
                { page: "focus", name: "Focus", glyph: "\u{F0594}", state: Focus.status || "Off" },
            ]
            Rectangle {
                id: tile
                required property var modelData
                function go() { SettingsApp.show(modelData.page) }
                Layout.fillWidth: true
                implicitHeight: 64
                radius: Theme.radius
                color: tileArea.pressed ? Theme.fillActive : tileArea.containsMouse ? Theme.fillHover : Theme.fill
                border { color: Theme.stroke; width: 1 }
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData.name + ", " + modelData.state
                Accessible.onPressAction: go()
                Keys.onReturnPressed: go()
                Keys.onSpacePressed: go()
                FocusRing {}
                Text {
                    id: sign
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    text: tile.modelData.glyph
                    color: Theme.accent
                    font { family: Theme.iconFont; pixelSize: Theme.glyphL }
                }
                Column {
                    anchors { left: sign.right; leftMargin: 14; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; elide: Text.ElideRight; text: tile.modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold } }
                    Text { width: parent.width; elide: Text.ElideRight; text: tile.modelData.state; color: Theme.subtext; font { family: Theme.font; pixelSize: Theme.fontCaption } }
                }
                MouseArea { id: tileArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.go() }
            }
        }
    }

    SettingGroup {
        title: "Quick switches"
        SettingRow { label: "Dark mode"; saves: ["appearance.mode"]; Toggle { checked: !Theme.light; onToggled: on => Config.set("appearance", "mode", on ? "dark" : "light") } }
        SettingRow { label: "Night Light"; hint: "Warmer colours, easier on the eyes in the evening"; Toggle { checked: NightLight.active; onToggled: NightLight.toggle() } }
        SettingRow { label: "Do Not Disturb"; hint: "Notifications wait in the notification centre"; Toggle { checked: Notifications.dnd; onToggled: Notifications.toggleDnd() } }
        SettingRow { label: "Keep awake"; hint: "The screen stays on and the computer doesn't sleep"; Toggle { checked: Caffeine.active; onToggled: Caffeine.toggle() } }
    }

    SettingGroup {
        id: recent
        // entries whose page or row is gone (an update moved it) are skipped
        readonly property var entries: Array.from(Config.system.recentSettings).map(e => e.split("|")).filter(e => SettingsApp.shownPages.some(p => p.id === e[0]))
        visible: entries.length > 0
        title: "Changed lately"
        Repeater {
            model: recent.entries
            SettingRow {
                required property var modelData
                label: modelData[1]
                hint: SettingsApp.pageName(modelData[0])
                PillButton { text: "Open"; Accessible.name: "Open " + modelData[1]; onClicked: SettingsApp.openResult({ page: modelData[0], label: modelData[1], group: "" }) }
            }
        }
    }
}
