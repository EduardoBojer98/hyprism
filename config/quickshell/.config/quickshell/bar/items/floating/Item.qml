import QtQuick
import qs

// Whether new windows open floating or tiled; click switches (the Control Center's Floating tile, Settings > Windows).
BarIndicator {
    drawn: floats ? "float" : "tiled"
    readonly property bool floats: Config.windows.floatAll
    glyph: floats ? "\u{F05B2}" : "\u{F056E}"
    word: floats ? "float" : "tile"
    tip: floats ? "New windows open floating: click to tile them" : "New windows tile: click to open them floating"
    active: floats
    onPressed: Config.set("windows", "floatAll", !floats)
}
