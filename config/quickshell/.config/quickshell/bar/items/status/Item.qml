import QtQuick
import qs

// Network, Bluetooth, sound and battery in one item; a click opens the whole Control Center. Scroll: volume.
BarStatus {
    required property var bar
    readonly property var layout: Theme.barLayoutFor(bar.monitor?.name ?? "")
    battery: Sys.hasBattery && ![].concat(layout.start, layout.center, layout.end).some(i => BarItems.base(i) === "battery")   // not twice
    actions: bar.cfg
    vertical: bar.vertical; mode: bar.voice; tone: bar.tone; family: bar.family
    tip: "Quick settings" + (Sys.hasBattery ? "\n" + Sys.batterySays : "")
}
