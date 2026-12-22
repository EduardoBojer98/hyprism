import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

// Sound: the output (volume, balance, a left/right test, the device to play through and your name for it), the input
// (volume, a level meter, the device, which apps are listening), each app's volume and where it plays, and the alert sounds.
ColumnLayout {
    id: page
    spacing: 20

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioSink)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioSource)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream)
    readonly property var listeners: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioInStream)
    readonly property var out: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var mic: Pipewire.defaultAudioSource?.audio ?? null

    function name(n) { return Sys.deviceName(n) }
    function app(n) { return n.properties["application.name"] || name(n) }
    // what kind of device, from its PipeWire name and description
    function kind(n, input) {
        const s = ((n?.name ?? "") + " " + (n?.description ?? "")).toLowerCase()
        return s.includes("bluez") ? "Bluetooth" : /hdmi|displayport/.test(s) ? "On a screen (HDMI or DisplayPort)"
            : /headphone|headset/.test(s) ? "Headphones" : s.includes("usb") ? "USB" : input ? "Built-in microphone" : "Speakers"
    }
    // the loudest channel is the volume; moving it keeps the balance between the channels
    function level(a) { return a ? (a.volumes.length ? Math.max(...a.volumes) : a.volume) : 0 }
    function setLevel(a, v) {
        if (!a) return
        a.muted = false
        const m = level(a)
        if (a.volumes.length > 1 && m > 0.001) a.volumes = a.volumes.map(x => x * v / m); else a.volume = v
    }
    // balance -1 (left) .. 1 (right), for two channels
    readonly property bool stereo: (out?.volumes.length ?? 0) === 2
    readonly property real balance: stereo && level(out) > 0.001 ? (out.volumes[1] - out.volumes[0]) / level(out) : 0
    function setBalance(b) {
        if (!stereo) return
        if (Math.abs(b) < 0.06) b = 0   // snaps to the middle
        const m = level(out)
        out.volumes = [m * (b > 0 ? 1 - b : 1), m * (b < 0 ? 1 + b : 1)]
    }
    function test(sound) {
        Quickshell.execDetached(["sh", "-c", "canberra-gtk-play -i \"$1\" -d Hyprism 2>/dev/null || pw-play \"/usr/share/sounds/freedesktop/stereo/$1.oga\"", "sh", sound])
    }

    // the microphone's level: only while you ask for it, and it stops by itself, so no app looks like it is listening
    PwNodePeakMonitor {
        id: meter
        readonly property real shown: Math.pow(Math.min(1, peak), 0.5)   // speech sits low on a straight scale
        property real top: 0
        node: Pipewire.defaultAudioSource
        enabled: meterOff.running && SettingsApp.open
        onEnabledChanged: top = 0
        onPeakChanged: top = Math.max(peak, top * 0.98)
    }
    Timer { id: meterOff; interval: 30000 }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource, ...page.streams, ...page.listeners] }

    SettingGroup {
        title: "Output"
        SettingRow {
            label: "Volume"
            hint: page.out ? page.name(Pipewire.defaultAudioSink) : "No sound output found"
            Slider {
                width: 300
                accessibleName: "Output volume"
                value: page.out?.muted ? 0 : page.level(page.out) / Sys.volumeMax
                onMoved: v => page.setLevel(page.out, v * Sys.volumeMax)
                Rectangle {   // where 100% is
                    visible: Config.sound.boost
                    x: 9 + (parent.width - 18) / Sys.volumeMax - 1; y: parent.height / 2 + 6
                    width: 2; height: 5; radius: 1
                    color: Theme.subtext
                }
            }
            Readout { audio: page.out }
        }
        SettingRow {
            label: "Louder than 100%"
            hint: "Up to 150%, for quiet videos. Can crackle, and is hard on small speakers"
            ConfigToggle { section: "sound"; key: "boost"; onToggled: on => { if (!on && page.level(page.out) > 1) page.setLevel(page.out, 1) } }
        }
        SettingRow {
            visible: page.stereo
            label: "Balance"
            hint: "Click the readout to centre it"
            Slider {
                width: 300
                accessibleName: "Balance"
                value: (page.balance + 1) / 2
                onMoved: v => page.setBalance(v * 2 - 1)
            }
            Text {
                width: 60   // as wide as a Readout, so the sliders line up
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: Math.abs(page.balance) < 0.01 ? "Centre" : (page.balance < 0 ? "L " : "R ") + Math.round(Math.abs(page.balance) * 100) + "%"
                color: Theme.subtext
                font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } }
                MouseArea { anchors { fill: parent; margins: -4 } cursorShape: Qt.PointingHandCursor; onClicked: page.setBalance(0); Accessible.role: Accessible.Button; Accessible.name: "Centre the balance" }
            }
        }
        SettingRow {
            visible: page.out !== null
            label: "Test"
            hint: page.stereo ? "A voice from each side, to check the balance and the cables" : "A short test sound"
            Row {
                spacing: Theme.spaceS
                PillButton { visible: page.stereo; text: "Left"; onClicked: page.test("audio-channel-front-left") }
                PillButton { visible: page.stereo; text: "Right"; onClicked: page.test("audio-channel-front-right") }
                PillButton { visible: !page.stereo; text: "Play"; onClicked: page.test("audio-test-signal") }
            }
        }
    }

    SettingGroup {
        title: "Play sound through"
        visible: page.sinks.length > 0
        Repeater {
            model: ScriptModel { values: page.sinks }
            Device { input: false }
        }
    }

    SettingGroup {
        title: "Input"
        SettingRow {
            visible: page.sources.length === 0
            label: "No microphone found"
            hint: "Plug one in, or check that the built-in one isn't switched off"
        }
        SettingRow {
            visible: page.sources.length > 0
            label: "Microphone volume"
            hint: page.mic?.muted ? "Muted: apps hear silence" : ""
            Slider {
                width: 300
                accessibleName: "Microphone volume"
                value: page.mic?.muted ? 0 : page.level(page.mic)
                onMoved: v => page.setLevel(page.mic, v)
            }
            Readout { audio: page.mic }
        }
        SettingRow {
            visible: page.sources.length > 0
            label: "Check your microphone"
            hint: !meter.enabled ? "Shows how loud it hears you. Nothing is recorded" : meter.top > 0.98 ? "Too loud: turn the microphone down a little"
                : meter.top > 0.05 ? "It hears you" : "Say something…"
            Row {   // 20 marks that fill with the level
                visible: meter.enabled
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Repeater {
                    model: 20
                    Rectangle {
                        required property int index
                        width: 6; height: 16; radius: Math.min(2, Theme.radiusSmall)
                        color: index / 20 < meter.shown ? (index > 17 ? Theme.error : index > 14 ? Theme.warning : Theme.accent) : Theme.fillActive
                    }
                }
            }
            PillButton { text: meter.enabled ? "Stop" : "Start"; onClicked: meter.enabled ? meterOff.stop() : meterOff.restart() }
        }
        Repeater {
            model: ScriptModel { values: page.sources }
            Device { input: true }
        }
        SettingRow {
            visible: page.sources.length > 0
            label: page.listeners.length ? "Listening now" : "No app is listening"
            hint: page.listeners.length ? Array.from(new Set(page.listeners.map(n => page.app(n)))).join(", ") : "Apps that record from the microphone show here while they do"
        }
    }

    SettingGroup {
        title: "Applications"
        SettingRow {
            visible: page.streams.length === 0
            label: "No app is playing sound right now"
        }
        Repeater {
            model: ScriptModel { values: page.streams }
            SettingRow {
                id: stream
                required property var modelData
                // where it plays now: the device its link goes to
                PwNodeLinkTracker { id: links; node: stream.modelData }
                readonly property var device: links.linkGroups.map(g => g.target).find(n => n && page.sinks.includes(n)) ?? null
                label: page.app(modelData)
                hint: modelData.properties["media.name"] ?? ""
                Slider {
                    width: page.sinks.length > 1 ? 180 : 260
                    accessibleName: page.app(modelData) + " volume"
                    value: modelData.audio?.muted ? 0 : page.level(modelData.audio)
                    onMoved: v => page.setLevel(modelData.audio, v)
                }
                Readout { audio: modelData.audio }
                Dropdown {
                    visible: page.sinks.length > 1
                    width: 170
                    accessibleName: page.app(stream.modelData) + " plays through"
                    options: page.sinks.map(n => page.name(n))
                    current: stream.device ? page.name(stream.device) : "Choose a device"
                    // PulseAudio's side of PipeWire knows a stream by its serial number
                    onPicked: v => Quickshell.execDetached(["pactl", "move-sink-input", String(stream.modelData.properties["object.serial"]), page.sinks.find(n => page.name(n) === v).name])
                }
            }
        }
    }

    SettingGroup {
        title: "Alert sounds"
        SettingRow {
            label: "Notification sounds"
            hint: "One sound for each priority, and Do Not Disturb, are set with the notifications"
            PillButton { text: "Open Notifications"; onClicked: SettingsApp.show("notifications") }
        }
    }

    property string expanded: ""   // the device whose details are open, by its PipeWire name
    // one output or input: in use or a button to switch, and your own name for it
    component Device: SettingsDeviceRow {
        id: dev
        required property var modelData
        property bool input
        readonly property bool used: modelData === (input ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink)
        readonly property string key: modelData?.name ?? ""
        readonly property string what: page.kind(modelData, input)
        glyph: input ? "\u{F036C}" : ({ Bluetooth: "\u{F00AF}", Headphones: "\u{F02CB}", "On a screen (HDMI or DisplayPort)": "\u{F0379}" })[what] ?? "\u{F04C3}"
        title: page.name(modelData)
        selected: used
        status: (used ? "In use · " : "") + what
        open: page.expanded === key
        onToggled: page.expanded = open ? "" : key
        actions: PillButton {
            visible: !dev.used
            text: "Use"
            Accessible.name: "Use " + dev.title
            onClicked: dev.input ? Pipewire.preferredDefaultAudioSource = dev.modelData : Pipewire.preferredDefaultAudioSink = dev.modelData
        }
        SettingRow {
            label: "Name"
            hint: "What this computer calls it. Empty: its own name"
            TextField {
                id: nameField
                width: 220
                text: Config.sound.names?.[dev.key] ?? ""
                placeholder: dev.modelData?.description ?? ""
                accessibleName: "Name"
                onAccepted: rename.clicked()
            }
            PillButton {
                id: rename
                text: "Rename"
                enabled: nameField.text.trim() !== (Config.sound.names?.[dev.key] ?? "")
                onClicked: {
                    if (!enabled) return
                    const all = Object.assign({}, Config.sound.names), n = nameField.text.trim().slice(0, 60)
                    if (n) all[dev.key] = n; else delete all[dev.key]
                    Config.set("sound", "names", all)
                }
            }
        }
        SettingsFacts { items: [["Own name", dev.modelData?.description], ["Type", dev.what]] }
    }

    // the volume beside a slider, with a speaker to click to mute or unmute
    component Readout: Row {
        id: ro
        property var audio
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter
        Accessible.role: Accessible.CheckBox
        Accessible.name: "Mute"
        Accessible.checked: ro.audio?.muted ?? false
        Accessible.onPressAction: if (ro.audio) ro.audio.muted = !ro.audio.muted
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ro.audio?.muted ? "\u{F075F}" : "\u{F057E}"
            color: ro.audio?.muted ? Theme.warning : roArea.containsMouse ? Theme.text : Theme.subtext
            font { family: Theme.iconFont; pixelSize: Theme.iconSmall }
            MouseArea { id: roArea; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (ro.audio) ro.audio.muted = !ro.audio.muted }
            ToolTipText { shown: roArea.containsMouse; text: ro.audio?.muted ? "Unmute" : "Mute" }
        }
        Text {
            width: 44
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: ro.audio?.muted ? "Muted" : Math.round(page.level(ro.audio) * 100) + "%"
            color: ro.audio?.muted ? Theme.warning : Theme.subtext
            font { family: Theme.font; pixelSize: Theme.fontLabel; features: { "tnum": 1 } }
        }
    }
}
