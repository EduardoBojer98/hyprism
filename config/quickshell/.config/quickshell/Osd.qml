import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import QtQuick

// Pop-up above the dock (or at another edge / the centre) on the focused screen for volume, brightness, microphone
// mute, keyboard layout and caps lock changes. Nothing shows for the state at shell start, only for changes.
// Volume, mic and layout follow the system by themselves; brightness is pushed by the key binds:
//   qs ipc call osd brightness <percent>
// Test hook: qs ipc call osd test <volume|brightness|micMute|layout|capsLock> <text>
PanelWindow {
    id: osd

    property string icon
    property real value
    property string label                // a word instead of the level bar ("Mic muted", "US")
    property bool armed: false           // set a moment after start, so the initial state stays quiet
    readonly property string pos: Config.osd.position
    property var lock: null              // { kind: "caps" | "num", on }: a lock key, drawn as its keycap
    property real fullAt: 1              // the value a full bar stands for: 1.5 with Louder than 100%

    // kind is the settings key that turns this one on or off
    function show(kind, i, v, t, max, key) {
        if (!armed || !Config.osd[kind]) return
        present(i, v, t, max, key)
    }
    function present(i, v, t, max, key) {
        lock = key ?? null
        fullAt = max ?? 1
        icon = i
        value = v
        label = t ?? ""
        hideTimer.interval = Config.osd.timeoutMs
        hideTimer.restart()
    }

    Timer { running: true; interval: Theme.startQuiet; onTriggered: osd.armed = true }

    // Settings > On-Screen Display > Screen: the main screen (Settings > Displays; else the one you
    // work on), or always the screen you work on (Hyprland's focused monitor, which follows the cursor)
    screen: Config.osd.screen === "cursor" ? (Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Displays.popupScreen)
                                           : Displays.popupScreen
    anchors.bottom: pos === "bottom"
    anchors.top: pos === "top"
    anchors.left: pos === "left"
    anchors.right: pos === "right"
    // clear of the bar and the dock (a hiding one too, it shows when the pointer is there)
    function room(side) { return Theme.reserve(side) + (Config.dock.enabled && Config.dock.autoHide && Theme.dockEdge === side ? Theme.dockThickness + Theme.dockLift : 0) + 32 }
    margins { bottom: room("bottom"); top: room("top"); left: room("left"); right: room("right") }
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    exclusiveZone: 0
    color: "transparent"
    visible: card.opacity > 0
    WlrLayershell.namespace: "qs-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {} // never takes input

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [osd.sink, osd.source] }

    Connections {
        target: osd.sink?.audio ?? null
        function onVolumesChanged() { osd.show("volume", "\u{F057E}", osd.sink.audio.volume, "", Sys.volumeMax) }
        function onMutedChanged() { osd.show("volume", osd.sink.audio.muted ? "\u{F075F}" : "\u{F057E}", osd.sink.audio.muted ? 0 : osd.sink.audio.volume, "", Sys.volumeMax) }
    }
    Connections {
        target: osd.source?.audio ?? null
        function onMutedChanged() { osd.show("micMute", osd.source.audio.muted ? "\u{F036D}" : "\u{F036C}", 0, osd.source.audio.muted ? "Mic muted" : "Mic on") }
    }
    Connections {
        target: Keyboard
        function onShortChanged() { osd.show("layout", "\u{F030C}", 0, Keyboard.short) }
    }

    // changed by a key with nothing else to see: the touchpad and fan keys of a laptop
    Connections {
        target: Inputs
        function onTouchpadChanged() { osd.show("modes", Inputs.touchpad ? "\u{F07F8}" : "\u{F0933}", 0, Inputs.touchpad ? "Touchpad on" : "Touchpad off") }
    }
    Connections {
        target: PowerMode
        function onProfileChanged() { osd.show("modes", ["\u{F0F86}", "\u{F0F85}", "\u{F04C5}"][PowerMode.profile], 0, ["Silent", "Balanced", "Performance"][PowerMode.profile]) }
    }

    // Caps Lock and Num Lock as Keyboard reads them from Hyprland (all keyboards, with or without a light)
    Connections {
        target: Keyboard
        function onCapsLockChanged() { if (Keyboard.locksKnown && Config.osd.capsLock) osd.show("capsLock", "\u{F0632}", 0, Keyboard.capsLock ? "Caps Lock on" : "Caps Lock off", 1, { kind: "caps", on: Keyboard.capsLock }) }
        function onNumLockChanged() { if (Keyboard.locksKnown && Config.osd.capsLock) osd.show("capsLock", "\u{F03A0}", 0, Keyboard.numLock ? "Num Lock on" : "Num Lock off", 1, { kind: "num", on: Keyboard.numLock }) }
    }

    IpcHandler {
        target: "osd"
        function caps(): void { Keyboard.readLocks() }   // older binds.lua
        function brightness(percent: int): void { Sys.brightness = percent; osd.show("brightness", "\u{F00DF}", percent / 100) }
        function test(kind: string, text: string): void { if (Config.osd[kind]) osd.present("\u{F030C}", 0, text) }
    }

    Timer { id: hideTimer; interval: 1400 }

    // Settings > On-Screen Display > Show a sample
    Connections { target: SettingsApp; function onOsdDemo(s) { osd.present(s.icon, s.level, s.label, 1, s.lock) } }

    OsdCard {
        id: card
        anchors.fill: parent
        icon: osd.icon
        level: osd.value
        fullAt: osd.fullAt
        label: osd.label
        lock: osd.lock
        look: Config.osd.style
        size: Config.osd.size
        opacity: hideTimer.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: hideTimer.running ? Theme.enter : Theme.exit; easing.type: Theme.easing } }
    }
}
