import QtQuick
import QtQuick.Layouts

// A keyboard with the keys that do something under the held modifiers filled in; pointing at one says what
// (Settings > Shortcuts). `taken` is { "key in lower case": "what it does" }.
Item {
    id: map
    property var taken: ({})
    property string said: ""        // what the key under the pointer does
    readonly property var rows: [
        [["Esc", "escape"], ["F1"], ["F2"], ["F3"], ["F4"], ["F5"], ["F6"], ["F7"], ["F8"], ["F9"], ["F10"], ["F11"], ["F12"], ["Prt", "print"]],
        [["`", "grave"], ["1"], ["2"], ["3"], ["4"], ["5"], ["6"], ["7"], ["8"], ["9"], ["0"], ["-", "minus"], ["=", "equal"], ["⌫", "backspace", 1.7]],
        [["Tab", "tab", 1.5], ["Q"], ["W"], ["E"], ["R"], ["T"], ["Y"], ["U"], ["I"], ["O"], ["P"], ["[", "bracketleft"], ["]", "bracketright"], ["\\", "backslash", 1.2]],
        [["Caps", "-", 1.8], ["A"], ["S"], ["D"], ["F"], ["G"], ["H"], ["J"], ["K"], ["L"], [";", "semicolon"], ["'", "apostrophe"], ["Enter", "return", 1.95]],
        [["Shift", "-", 2.3], ["Z"], ["X"], ["C"], ["V"], ["B"], ["N"], ["M"], [",", "comma"], [".", "period"], ["/", "slash"], ["↑", "up"], ["Del", "delete", 1.4]],
        [["Ctrl", "-", 1.3], ["Super", "super_l", 1.3], ["Alt", "-", 1.3], ["Space", "space", 6.2], ["←", "left"], ["↓", "down"], ["→", "right"], ["Home", "home", 1.3]]
    ]
    readonly property real unit: Math.min(46, (width + 4) / 14.9)
    implicitHeight: col.height
    Accessible.role: Accessible.Graphic
    Accessible.name: "Keys in use: " + Object.keys(taken).join(", ")
    Column {
        id: col
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 4
        Repeater {
            model: map.rows
            Row {
                required property var modelData
                spacing: 4
                Repeater {
                    model: modelData
                    Rectangle {
                        id: key
                        required property var modelData
                        readonly property string does: map.taken[modelData[1] ?? modelData[0].toLowerCase()] ?? ""
                        width: map.unit * (modelData[2] ?? 1) + 4 * ((modelData[2] ?? 1) - 1) - 4; height: map.unit * 0.78
                        radius: Theme.radiusSmall / 2
                        color: does ? (hover.hovered ? Theme.accent : Theme.accentWash) : Theme.fill
                        border { width: 1; color: does ? Theme.accent : Theme.stroke }
                        Text {
                            anchors.centerIn: parent
                            text: key.modelData[0]
                            color: key.does ? (hover.hovered ? Theme.accentText : Theme.text) : Theme.muted
                            font { family: Theme.font; pixelSize: Theme.fontCaption; weight: key.does ? Font.DemiBold : Font.Normal }
                        }
                        HoverHandler { id: hover; onHoveredChanged: map.said = hovered ? key.does : map.said === key.does ? "" : map.said }
                    }
                }
            }
        }
    }
}
