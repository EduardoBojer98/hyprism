import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// Shared Monitor: a monitor (or up to four, switched together) used by this computer and another one (a work PC, a console),
// switched over DDC/CI from the Control Center or the monitor's own buttons. Edits settings.json
// (monitorShare) on Save; SettingsSync.qml writes ~/.config/monswitch.conf for ~/.local/bin/monswitch
// (monswitch.conf.off while it's switched off, so the values are kept).
ColumnLayout {
    id: page
    spacing: 20

    Text {
        visible: page.scanned && page.found.length === 0
        Layout.fillWidth: true
        text: "Could not read the monitor's inputs; these are the usual codes."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }

    // VCP 0x60 values most monitors use (MCCS); a value outside this list shows as "Other"
    readonly property var presets: [["0x11", "HDMI 1"], ["0x12", "HDMI 2"], ["0x13", "HDMI 3"],
                                    ["0x0f", "DisplayPort 1"], ["0x10", "DisplayPort 2"], ["0x1b", "USB-C"]]
    property bool enabled: false
    property string out: ""
    property string mine: "0x11"
    property string other: "0x12"
    property string mirror: ""
    property string mirrorMode: ""
    property string status: ""
    property var more: []         // more monitors switched with it: [{ output, thisInput, otherInput }]
    readonly property string snapshot: JSON.stringify([enabled, out, mine, other, mirror, mirrorMode.trim(), more])
    property string savedState: snapshot   // page state as last loaded or saved
    readonly property bool dirty: snapshot !== savedState
    property var found: []        // from `monswitch inputs`: [{ output, model, current, inputs: [{ code, name }] }]
    property bool scanned: false
    // [code, text] rows for a monitor's input dropdowns: its own list when it gave one, else the usual codes
    function tableOf(output) {
        const m = found.find(x => x.output === output)
        return m && m.inputs.length ? m.inputs.map(i => [i.code, i.name + (i.code === m.current ? " (now)" : "")])
                                    : presets.map(p => [p[0], `${p[1]} (${p[0]})`])
    }
    readonly property var table: tableOf(out)
    readonly property var outputs: {
        const names = found.length ? found.map(m => m.output) : Hyprland.monitors.values.map(m => m.name).filter(n => Machine.realScreen(n))
        if (out && !names.includes(out)) names.push(out)
        return names
    }

    function label(v, t) { t = t ?? table; const p = t.find(x => x[0] === v.toLowerCase()); return p ? p[1] : `Other (${v})` }
    function options(v, t) { t = t ?? table; const l = t.map(p => p[1]); return t.some(p => p[0] === v.toLowerCase()) ? l : l.concat([label(v, t)]) }
    function valueOf(option, t) { return (t ?? table).find(x => x[1] === option)?.[0] ?? option.match(/\((0x[0-9a-fA-F]+)\)/)?.[1] ?? "" }
    function setMore(i, key, value) { const l = JSON.parse(JSON.stringify(more)); l[i][key] = value; more = l }

    function save() {
        if (enabled && (!out || !mine || !other)) { status = "Pick the monitor and both inputs first"; return }
        if (enabled && mine === other) { status = "The two inputs must differ"; return }
        if (enabled && more.some(m => m.thisInput === m.otherInput)) { status = "Each monitor's two inputs must differ"; return }
        if (enabled && new Set([out].concat(more.map(m => m.output))).size !== more.length + 1) { status = "Pick a different monitor for each row"; return }
        // Config.set checks each value (plain names, input codes, a mode like 1920x1080@60) and says why not
        const c = { enabled: enabled, output: out, thisInput: mine, otherInput: other, mirror: mirror, mirrorMode: mirrorMode.trim(), more: more }
        for (const k of Object.keys(c)) { const err = Config.set("monitorShare", k, c[k]); if (err) { status = "Couldn't save: " + err; return } }
        status = "Saved"
        savedState = snapshot
    }

    function load() {
        const c = Config.monitorShare
        enabled = c.enabled; out = c.output || (Hyprland.monitors.values.find(x => !x.name.startsWith("eDP") && Machine.realScreen(x.name))?.name ?? "")
        mine = c.thisInput; other = c.otherInput; mirror = c.mirror; mirrorMode = c.mirrorMode; more = JSON.parse(JSON.stringify(c.more ?? []))
        savedState = snapshot
    }
    Component.onCompleted: load()

    Process {   // which monitors answer DDC/CI and what inputs each one offers; run when the page opens with sharing on
        running: page.enabled   // off: no slow DDC probe of every monitor
        command: ["monswitch", "inputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.found = JSON.parse(text) } catch (e) { page.found = [] }
                page.scanned = true
            }
        }
    }

    Process {   // the input the monitor shows right now
        id: detect
        command: ["sh", "-c", "b=$(readlink -f /sys/class/drm/card*-\"$1\"/ddc | sed 's/.*i2c-//'); ddcutil --bus \"$b\" getvcp 60 --terse 2>/dev/null | awk '$1 == \"VCP\" {sub(/^x/, \"0x\", $4); print $4}'", "sh", page.out]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v) { page.mine = v; page.status = "This computer is on " + page.label(v) }
                else page.status = "The monitor didn't answer (DDC/CI off in its menu, or not connected)"
            }
        }
    }

    SettingGroup {
        SettingRow {
            label: "Share a monitor with another computer"
            hint: "Adds a monitor button to the Control Center and follows switches you make with the monitor's own buttons"
            Toggle { checked: page.enabled; onToggled: c => { page.enabled = c; if (!c) page.save() } }   // off takes effect at once
        }
    }

    Text {   // off: what it is for
        visible: !page.enabled
        Layout.fillWidth: true
        text: "For one monitor with two computers plugged in, like this one and a work laptop. Turn it on, pick the monitor and which input each computer uses, and a click here or in the Control Center hands the screen over. No cable to move."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontLabel }
    }

    SettingGroup {
        title: "Monitor and inputs"
        visible: page.enabled
        SettingRow {
            label: "Monitor"
            Dropdown { width: 200; options: page.outputs; current: page.out; onPicked: v => page.out = v }
        }
        SettingRow {
            label: "This computer's input"
            hint: "Detect while the monitor shows this computer"
            Dropdown { width: 200; options: page.options(page.mine); current: page.label(page.mine); onPicked: v => page.mine = page.valueOf(v) }
            PillButton { text: "Detect"; onClicked: { page.status = "Asking the monitor…"; detect.running = true } }
        }
        SettingRow {
            label: "Other computer's input"
            Dropdown { width: 200; options: page.options(page.other); current: page.label(page.other); onPicked: v => page.other = page.valueOf(v) }
        }
        SettingRow {
            label: "While it's away, mirror"
            hint: "Some monitors drop the other input without a signal from this computer, so it mirrors this screen instead of turning off"
            Dropdown { width: 200; options: Hyprland.monitors.values.map(m => m.name).filter(n => n !== page.out && Machine.realScreen(n)); current: page.mirror; onPicked: v => page.mirror = v }
        }
        SettingRow {
            label: "Mirror mode"
            hint: "Resolution@refresh both computers' screens support"
            TextField { width: 160; text: page.mirrorMode; invalid: !/^(\d{3,5}x\d{3,5}(@\d{2,3}(\.\d+)?)?)?$/.test(text.trim()); onTextChanged: page.mirrorMode = text }
        }
    }

    // more monitors on the same two computers: they switch with the one above (it decides which side is showing)
    SettingGroup {
        title: "Also switch"
        visible: page.enabled
        Repeater {
            model: page.more.length
            SettingRow {
                id: extra
                required property int index
                readonly property var m: page.more[index]
                readonly property var t: page.tableOf(m.output)
                label: m.output || "No other monitor can be switched from here"
                hint: "This computer's input, then the other computer's"
                RowLayout {
                    spacing: Theme.spaceS
                    Dropdown { width: 130; accessibleName: "Monitor"; options: page.outputs.filter(o => o !== page.out); current: extra.m.output; onPicked: v => page.setMore(extra.index, "output", v) }
                    Dropdown { width: 150; accessibleName: "This computer's input"; options: page.options(extra.m.thisInput, extra.t); current: page.label(extra.m.thisInput, extra.t); onPicked: v => page.setMore(extra.index, "thisInput", page.valueOf(v, extra.t)) }
                    Dropdown { width: 150; accessibleName: "Other computer's input"; options: page.options(extra.m.otherInput, extra.t); current: page.label(extra.m.otherInput, extra.t); onPicked: v => page.setMore(extra.index, "otherInput", page.valueOf(v, extra.t)) }
                    PillButton { text: "Remove"; onClicked: page.more = page.more.filter((_, i) => i !== extra.index) }
                }
            }
        }
        SettingRow {
            label: page.more.length ? "Another monitor" : "More than one shared monitor"
            hint: page.more.length >= 3 ? "Up to four monitors in all" : "For a desk where several monitors go to the other computer together"
            PillButton {
                text: "Add a monitor"
                enabled: page.more.length < 3
                onClicked: {
                    const free = page.outputs.find(o => o !== page.out && !page.more.some(m => m.output === o)) ?? ""
                    page.more = page.more.concat([{ output: free, thisInput: page.mine, otherInput: page.other }])
                }
            }
        }
    }

    RowLayout {
        visible: page.enabled || page.dirty
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: page.status
            color: Theme.subtext
            wrapMode: Text.Wrap
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
        Text {
            visible: page.dirty
            text: "Unsaved changes"
            color: Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontCaption }
        }
        PillButton { text: "Save"; primary: true; onClicked: page.save() }
    }

    Text {
        visible: page.enabled
        Layout.fillWidth: true
        text: "The monitor's own menu must have DDC/CI turned on, which lets a computer switch its input. If an input isn't in the list, Detect reads the one in use now."
        color: Theme.subtext
        wrapMode: Text.Wrap
        font { family: Theme.font; pixelSize: Theme.fontCaption }
    }
}
