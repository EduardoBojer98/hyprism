import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

// Battery & Power: the charge over time, battery state and health, power mode (and which one for each power source), what the
// lid does, what keeps the processor busy, other devices' batteries, charge limit (asusctl on ASUS, else the kernel's
// charge_control_end_threshold through pkexec, which asks for your password).
// Fans and power limits live on the ASUS Hardware page (asusd); not in ROG Control Center, which
// changes the same settings behind this setup's back.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var bat: UPower.displayDevice
    readonly property var laptopBattery: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    property int limit: -1       // -1: not read (yet)
    property int pendingLimit: 0

    Process {   // the first battery that has a charge limit (BAT0 or BAT1, depending on the laptop)
        running: true
        command: ["sh", "-c", "for f in /sys/class/power_supply/BAT*/charge_control_end_threshold; do [ -r \"$f\" ] && exec cat \"$f\"; done; exit 1"]
        stdout: StdioCollector { onStreamFinished: { const n = parseInt(text); page.limit = isNaN(n) ? -1 : n } }
    }
    Process {   // the UI follows only once the change succeeded
        id: limiter
        onExited: code => { if (code === 0) { page.limit = page.pendingLimit; page.limitError = "" } else page.limitError = "Couldn't change the charge limit" + (Machine.asus ? " (asusctl failed)" : " (cancelled or not allowed)") }
    }
    property string limitError: ""

    // ---- the charge over the last day or week, from UPower's own history
    property int span: 24        // hours
    property var history: []     // [ms, %], oldest first
    Process {
        id: historyRead
        command: ["sh", "-c", 'd=$(upower -e | grep -m1 battery_BAT) && busctl --json=short call org.freedesktop.UPower "$d" org.freedesktop.UPower.Device GetHistory suu charge "$1" 300', "sh", String(page.span * 3600)]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.history = JSON.parse(text).data[0].filter(p => p[1] > 0).map(p => [p[0] * 1000, p[1]]).reverse() } catch (e) { page.history = [] }
            }
        }
    }
    onSpanChanged: historyRead.running = true
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: SettingsApp.open && page.laptopBattery !== null; onTriggered: historyRead.running = true }

    SettingGroup {
        title: "Charge"
        visible: page.laptopBattery !== null
        BatteryGraph { Layout.fillWidth: true; Layout.margins: Theme.spaceL; Layout.bottomMargin: 0; points: page.history; hours: page.span }
        SettingRow {
            label: page.span === 24 ? "Last 24 hours" : "Last 7 days"
            hint: "Bright where it was charging"
            Choice { accessibleName: "Time shown"; options: ["Day", "Week"]; index: page.span === 24 ? 0 : 1; onPicked: i => page.span = i ? 168 : 24 }
        }
    }

    SettingGroup {
        title: "Battery"
        SettingRow {
            label: Math.round((page.bat?.percentage ?? 0) * 100) + "%  ·  " + (page.bat?.state === UPowerDeviceState.PendingCharge ? "Plugged in, not charging" : page.bat?.state === UPowerDeviceState.FullyCharged ? "Full" : UPowerDeviceState.toString(page.bat?.state ?? 0))
            hint: {
                const s = page.bat?.state === UPowerDeviceState.Charging ? page.bat.timeToFull : page.bat?.timeToEmpty ?? 0
                return s > 0 && s < 86400 ? Math.floor(s / 3600) + " h " + Math.round(s % 3600 / 60) + " min " + (page.bat.state === UPowerDeviceState.Charging ? "until full" : "left") : ""
            }
        }
        SettingRow {
            visible: page.laptopBattery?.healthSupported ?? false
            label: "Battery health"
            hint: "Capacity compared to when it was new"
            Text {
                text: Math.round(page.laptopBattery?.healthPercentage ?? 0) + "%"
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold }
            }
        }
        SettingRow {
            visible: Machine.asus
            label: "Charge limit"
            hint: page.limitError !== "" ? page.limitError
                : page.limit < 0 ? "Couldn't read the charge limit from this battery"
                : page.limit >= 100 ? "Charges to full; 80% keeps the battery healthier when the laptop is mostly plugged in"
                : `Stops at ${page.limit}%, which keeps the battery healthy; pick 100% before a day away from a plug`
            Choice {
                enabled: page.limit >= 0
                opacity: enabled ? 1 : 0.5
                readonly property var values: [60, 80, 100]
                options: values.map(v => v + "%")
                index: values.indexOf(page.limit)
                onPicked: i => {
                    page.pendingLimit = values[i]
                    // not ASUS: write the limit now and in the boot-time file modules/laptop writes, as root (asks first);
                    // the value comes from this fixed list, never typed text
                    limiter.command = Machine.asus ? ["asusctl", "battery", "limit", String(values[i])]
                        : ["pkexec", "sh", "-c", 'for f in /sys/class/power_supply/BAT*/charge_control_end_threshold; do [ -w "$f" ] && echo "$1" >"$f"; done; '
                           + 'printf "w /sys/class/power_supply/BAT*/charge_control_end_threshold - - - - %s\\n" "$1" >/etc/tmpfiles.d/hyprism-charge-limit.conf', "sh", String(values[i])]
                    limiter.running = true
                }
            }
        }
    }

    SettingGroup {
        title: "Low battery warning"
        SettingRow {
            label: "Warn me"
            hint: "A notification while on battery; the critical one stays until you dismiss it"
            ConfigToggle { section: "battery"; key: "warn" }
        }
        SettingRow {
            visible: Config.battery.warn
            label: "Low at"
            ConfigChoice { section: "battery"; key: "warnAt"; values: [10, 15, 20, 30]; labels: ["10%", "15%", "20%", "30%"] }
        }
        SettingRow {
            visible: Config.battery.warn
            label: "Critical at"
            ConfigChoice { section: "battery"; key: "criticalAt"; values: [3, 5, 8]; labels: ["3%", "5%", "8%"] }
        }
    }

    SettingGroup {
        title: "Performance"
        SettingRow {
            label: "Power mode"
            hint: "Silent keeps fans low and saves battery; Performance lets the computer run hot and loud"
            Choice {
                options: page.modeNames
                index: PowerMode.profile
                onPicked: i => PowerMode.set(i)
            }
        }
        SettingRow {
            visible: page.laptopBattery !== null
            label: "When plugged in, switch to"
            saves: Machine.asus ? [] : ["battery.modeOnPower"]
            ModeChoice { battery: false }
        }
        SettingRow {
            visible: page.laptopBattery !== null
            label: "When unplugged, switch to"
            hint: page.modeError
            saves: Machine.asus ? [] : ["battery.modeOnBattery"]
            ModeChoice { battery: true }
        }
    }

    // The mode for each power source: asusd keeps it on ASUS laptops ("LowPower" is this firmware's quiet), else PowerMode.qml
    // follows Config.battery
    readonly property var modeNames: ["Silent", "Balanced", "Performance"]
    readonly property var modeIds: ["quiet", "balanced", "performance"]
    property var asusModes: ({})          // { ac: 0..2, battery: 0..2 }
    property string modeError: ""
    Process {
        id: asusRead
        running: Machine.asus
        command: ["asusctl", "profile", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const of = key => { const m = new RegExp("^" + key + " profile:? +(\\w+)", "m").exec(text); return m ? ({ quiet: 0, lowpower: 0, balanced: 1, performance: 2 })[m[1].toLowerCase()] ?? -1 : -1 }
                page.asusModes = { ac: of("AC"), battery: of("Battery") }
            }
        }
    }
    Process {
        id: asusSet
        onExited: code => { page.modeError = code === 0 ? "" : "Couldn't change it (asusctl failed)"; asusRead.running = true }
    }
    component ModeChoice: Choice {
        property bool battery
        readonly property string key: battery ? "modeOnBattery" : "modeOnPower"
        options: Machine.asus ? page.modeNames : ["Leave it"].concat(page.modeNames)
        index: Machine.asus ? page.asusModes[battery ? "battery" : "ac"] ?? -1 : page.modeIds.indexOf(Config.battery[key]) + 1
        onPicked: i => {
            if (!Machine.asus) { Config.set("battery", key, ["keep"].concat(page.modeIds)[i]); return }
            // asusctl also switches to that mode now; for the power source not in use, go back to the one that was on
            asusSet.command = ["sh", "-c", 'asusctl profile set "$1" "$2" && { [ -z "$3" ] || powermode "$3"; }', "sh",
                battery ? "--battery" : "--ac", ["LowPower", "Balanced", "Performance"][i], battery === UPower.onBattery ? "" : page.modeIds[PowerMode.profile]]
            asusSet.running = true
        }
    }

    // What the lid does is a system file (logind). The one written here sorts after the installer's, so it wins; it needs your password
    readonly property var lidWords: ({ "suspend": "Sleep", "suspend-then-hibernate": "Sleep, then hibernate", "hibernate": "Hibernate",
                                       "ignore": "Nothing", "lock": "Lock", "poweroff": "Shut down" })
    property var lid: ({})
    property string lidError: ""
    property bool canHibernate: false
    Process {
        id: lidRead
        running: true
        command: ["sh", "-c", "[ -d /proc/acpi/button/lid ] && echo lid=1; systemd-analyze cat-config systemd/logind.conf 2>/dev/null | grep -E '^HandleLidSwitch'; "
            + "busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager CanHibernate | grep -q yes && echo hibernate=1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.trim().split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1).trim() }
                page.canHibernate = o.hibernate === "1"
                page.lid = o
            }
        }
    }
    Process {
        id: lidWrite
        onExited: code => { page.lidError = code === 0 ? "" : code === 126 || code === 127 ? "Not changed: it needs your password" : "Couldn't change it"; lidRead.running = true }
    }
    readonly property var lidNow: [lid.HandleLidSwitch ?? "suspend", lid.HandleLidSwitchExternalPower ?? lid.HandleLidSwitch ?? "suspend", lid.HandleLidSwitchDocked ?? "ignore"]
    function setLid(which, action) {
        const v = lidNow.slice(); v[which] = action
        if (lidWrite.running || !v.every(a => lidWords[a])) return   // only words from the list above ever reach the file
        lidWrite.command = ["pkexec", "sh", "-c", 'mkdir -p /etc/systemd/logind.conf.d && printf "# Written by Hyprism Settings > Battery & Power\\n[Login]\\nHandleLidSwitch=%s\\nHandleLidSwitchExternalPower=%s\\nHandleLidSwitchDocked=%s\\n" "$1" "$2" "$3" '
                            + '>/etc/systemd/logind.conf.d/70-hyprism-lid.conf && systemctl reload systemd-logind', "sh", v[0], v[1], v[2]]
        lidWrite.running = true
    }
    SettingGroup {
        title: "When the lid closes"
        visible: page.lid.lid === "1"
        Repeater {
            model: ["On battery", "Plugged in", "With an external screen"]
            SettingRow {
                required property string modelData
                required property int index
                label: modelData
                hint: index === 0 ? page.lidError || "Changing these asks for your password" : ""
                Dropdown {
                    width: 200
                    accessibleName: "When the lid closes, " + modelData.toLowerCase()
                    readonly property var ids: ["suspend", "lock", "ignore", "poweroff"].concat(page.canHibernate ? ["suspend-then-hibernate", "hibernate"] : [])
                    options: ids.map(i => page.lidWords[i])
                    current: page.lidWords[page.lidNow[index]] ?? page.lidNow[index]
                    onPicked: v => { const id = ids.find(i => page.lidWords[i] === v); if (id !== page.lidNow[index]) page.setLid(index, id) }
                }
            }
        }
    }

    // ---- what is working hardest: the processor's time per app over the last second (top), your own and the system's
    property var busy: []        // [name, icon, % of the whole processor]
    Process {
        id: top
        environment: ({ LC_ALL: "C" })
        command: ["sh", "-c", "echo cpus $(nproc); top -bn2 -d1 -w 200 | awk '/^ *PID/ { n++; next } n == 2 && $9 > 0 { c = $12; for (i = 13; i <= NF; i++) c = c \" \" $i; print $9, c }'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n"), cpus = Number(lines.shift().split(" ")[1]) || 1, sum = {}
                for (const l of lines) { const i = l.indexOf(" "), n = l.slice(i + 1); if (n !== "top") sum[n] = (sum[n] ?? 0) + Number(l.slice(0, i)) }
                page.busy = Object.keys(sum).map(n => { const e = DesktopEntries.heuristicLookup(n); return [e?.name ?? (n === "qs" ? "Hyprism" : n), e?.icon ?? "", sum[n] / cpus] })
                    .sort((a, b) => b[2] - a[2]).filter(p => p[2] >= 2).slice(0, 5)
            }
        }
    }
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: SettingsApp.open; onTriggered: top.running = true }
    SettingGroup {
        title: "Working hardest now"
        SettingRow { visible: page.busy.length === 0; label: "Nothing much"; hint: "Apps that keep the processor busy show here; they drain the battery most" }
        Repeater {
            model: page.busy
            SettingRow {
                required property var modelData
                label: modelData[0]
                Rectangle {
                    width: 160; height: 6; radius: Theme.radius === 0 ? 0 : 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.fillActive
                    Rectangle { width: Math.max(parent.height, parent.width * Math.min(1, modelData[2] / 100)); height: parent.height; radius: parent.radius; color: modelData[2] > 40 ? Theme.warning : Theme.accent }
                }
                Text {
                    width: 44
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(modelData[2]) + "%"
                    color: Theme.subtext
                    font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } }
                }
            }
        }
    }

    // ---- headphones, mice and other things with a battery of their own
    readonly property var others: UPower.devices.values.filter(d => !d.isLaptopBattery && d.type !== UPowerDeviceType.LinePower && d.percentage > 0)
    SettingGroup {
        title: "Other batteries"
        visible: page.others.length > 0
        Repeater {
            model: page.others
            SettingRow {
                required property var modelData
                label: modelData.model || "Device"
                hint: UPowerDeviceType.toString(modelData.type)
                Text { anchors.verticalCenter: parent.verticalCenter; text: Math.round(modelData.percentage * 100) + "%"; color: modelData.percentage <= 0.15 ? Theme.warning : Theme.text; font { family: Theme.font; pixelSize: Theme.fontLabel; weight: Font.DemiBold } }
            }
        }
    }

    SettingGroup {
        visible: Machine.asus
        title: "ASUS hardware"
        SettingRow {
            label: "Temperatures, fans and power limits"
            PillButton { text: "Open"; onClicked: SettingsApp.show("asus") }
        }
    }
}
