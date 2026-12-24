import QtQuick
import qs

// Power button: opens the power menu.
BarIndicator {
    drawn: "power"
    mark: Theme.error
    glyph: "\u{F0425}"
    word: "power"
    tip: "Power menu"
    active: PowerMenu.open
    onPressed: PowerMenu.toggle()
}
