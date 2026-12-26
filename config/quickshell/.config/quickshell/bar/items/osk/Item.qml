import QtQuick
import qs

// On-screen keyboard button: opens and hides it.
BarIndicator {
    shown: Osk.installed
    glyph: "\u{F030C}"
    word: "keys"
    tip: Osk.visible ? "Hide the on-screen keyboard" : "Show the on-screen keyboard"
    active: Osk.visible
    onPressed: Osk.toggle()
}
