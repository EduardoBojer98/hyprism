pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// The bar items' flyouts: each opens beside its item and shows that topic's Control Center section, so
// there is one implementation per topic. Volume, network, Bluetooth, brightness, media, battery + power
// mode. Bar items call toggle(<name>); the status item opens the one for the icon clicked.
Singleton {
    id: root

    readonly property var all: ({ volume: volume, network: network, bluetooth: bluetooth, brightness: brightness, media: media, battery: battery })
    function toggle(name) { all[name]?.toggle() }
    function isOpen(name) { return all[name]?.open ?? false }
    // a Settings link inside any of them (or the Control Center) closes whichever is open
    function hideAll() { ControlCenter.hide(); for (const k in all) all[k].hide() }

    IpcHandler {   // qs ipc call flyout toggle volume   (opens beside its bar item on the pointer's screen)
        target: "flyout"
        function toggle(name: string): void { root.toggle(name) }
    }

    Flyout {
        id: volume
        name: "volume"
        big: Math.round(Sys.volume * 100) + "%"
        title: Sys.muted ? "Sound · muted" : "Sound"
        sub: Sys.nodeName(Sys.sink)
        page: "sound"
        ControlCenterSliders { host: volume.host; parts: ["sound", "mic"] }
    }
    Flyout {
        id: brightness
        name: "brightness"
        big: Sys.brightness >= 0 ? Sys.brightness + "%" : ""
        title: "Screen"
        sub: Sys.brightness >= 0 ? "Built-in screen" : ""
        page: "displays"
        onOpened: Sys.readBrightness()
        ControlCenterSliders { id: screens; host: brightness.host; parts: ["display"] }
        ControlCenterEmpty {   // no backlight and no other screen: say so, not an empty box
            shown: !screens.hasAny
            text: "No screen here reports its brightness. Screens that take DDC/CI show up here."
        }
    }
    Flyout {
        id: network
        name: "network"
        fixed: "wifi"
        // look for networks only while a list of them is on screen
        onOpened: if (Sys.wifi) Sys.wifi.scannerEnabled = true
        onClosed: if (Sys.wifi && !ControlCenter.open) Sys.wifi.scannerEnabled = false
        ControlCenterList { host: network.host; name: "wifi" }
    }
    Flyout {
        id: bluetooth
        name: "bluetooth"
        fixed: "bt"
        ControlCenterList { host: bluetooth.host; name: "bt" }
    }
    Flyout {
        id: media
        name: "media"
        title: Sys.player === null ? "Nothing playing" : ""
        sub: "Start music or a video and its controls show up here"
        ControlCenterMedia { visible: !idle; Layout.fillWidth: true }
    }
    Flyout {
        id: battery
        name: "battery"
        page: "power"
        pageLabel: "Power settings"
        readonly property var readings: ["battery", "battery_power", "battery_time", "cpu_temp", "fans"]
        onOpened: Metrics.want(readings, 2)
        onClosed: Metrics.unwant(readings)
        ControlCenterBattery { host: battery.host }
    }
}
